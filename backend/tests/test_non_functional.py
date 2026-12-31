"""Non-Functional QA Test Suite for Health App FastAPI Backend.

Covers:
1. Latency / Performance benchmarks (100 requests to /api/health and /api/bootstrap:
   assert p50 < 20ms, p95 < 50ms, p99 < 100ms, print exact metrics)
2. Concurrency / Throughput (50 concurrent mixed read/write threads against live Uvicorn
   hitting /api/bootstrap, /api/doses/toggle, and /api/drafts; assert 100% success,
   0 HTTP 500s, 0 SQLite lock errors, report req/sec)
3. Security (SQLi in payloads/queries/IDs, path traversal on file IDs, >15 MB upload -> 413,
   blocked executable/script MIME types -> 415, security headers verification)
4. Persistence & Reliability (restart app instance pointing to same SQLite file and verify
   newly created member, draft, dose log, and uploaded file survive intact)
"""

from __future__ import annotations

import concurrent.futures
import datetime as dt
import math
import socket
import threading
import time
from pathlib import Path

import httpx
import pytest
import uvicorn
from fastapi.testclient import TestClient

from app.database import get_uploads_dir
from app.main import MAX_UPLOAD_BYTES, create_app


def _percentile(sorted_values: list[float], pct: float) -> float:
    if not sorted_values:
        return 0.0
    k = (len(sorted_values) - 1) * (pct / 100.0)
    f = math.floor(k)
    c = math.ceil(k)
    if f == c:
        return sorted_values[int(k)]
    return sorted_values[f] + (sorted_values[c] - sorted_values[f]) * (k - f)


def _find_free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]


@pytest.fixture()
def nfr_client(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    db_file = tmp_path / "health_nfr.db"
    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(db_file))
    monkeypatch.delenv("HEALTH_APP_SKIP_SEED", raising=False)
    monkeypatch.delenv("HEALTH_APP_UPLOADS_DIR", raising=False)
    app = create_app()
    with TestClient(app) as client:
        yield client


def test_latency_benchmarks(nfr_client: TestClient) -> None:
    # Warm-up calls
    for _ in range(5):
        assert nfr_client.get("/api/health").status_code == 200
        assert nfr_client.get("/api/bootstrap").status_code == 200

    for endpoint in ("/api/health", "/api/bootstrap"):
        samples_ms: list[float] = []
        for _ in range(100):
            t0 = time.perf_counter()
            res = nfr_client.get(endpoint)
            elapsed_ms = (time.perf_counter() - t0) * 1000.0
            assert res.status_code == 200
            samples_ms.append(elapsed_ms)

        samples_ms.sort()
        p50 = _percentile(samples_ms, 50)
        p95 = _percentile(samples_ms, 95)
        p99 = _percentile(samples_ms, 99)
        min_ms = samples_ms[0]
        max_ms = samples_ms[-1]

        print(
            f"\n[PERF] {endpoint} (n=100): "
            f"min={min_ms:.2f}ms | p50={p50:.2f}ms | p95={p95:.2f}ms | p99={p99:.2f}ms | max={max_ms:.2f}ms"
        )

        assert p50 < 20.0, f"{endpoint} p50 latency {p50:.2f}ms exceeded 20ms SLA"
        assert p95 < 50.0, f"{endpoint} p95 latency {p95:.2f}ms exceeded 50ms SLA"
        assert p99 < 100.0, f"{endpoint} p99 latency {p99:.2f}ms exceeded 100ms SLA"


def test_concurrent_mixed_read_write_throughput(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    db_file = tmp_path / "health_concurrent.db"
    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(db_file))
    monkeypatch.delenv("HEALTH_APP_SKIP_SEED", raising=False)
    monkeypatch.delenv("HEALTH_APP_UPLOADS_DIR", raising=False)

    app = create_app()
    port = _find_free_port()
    config = uvicorn.Config(app, host="127.0.0.1", port=port, log_level="error")
    server = uvicorn.Server(config)
    thread = threading.Thread(target=server.run, daemon=True)
    thread.start()

    base_url = f"http://127.0.0.1:{port}"
    try:
        # Wait for server startup
        deadline = time.time() + 10.0
        while time.time() < deadline:
            try:
                r = httpx.get(f"{base_url}/api/health", timeout=1.0)
                if r.status_code == 200:
                    break
            except httpx.HTTPError:
                time.sleep(0.05)
        else:
            pytest.fail("Uvicorn test server failed to start within 10s")

        today = dt.date.today().isoformat()
        slots = ["morning", "afternoon", "evening", "night"]

        def worker(idx: int) -> tuple[str, int]:
            with httpx.Client(base_url=base_url, timeout=10.0) as hc:
                mod = idx % 3
                if mod == 0:
                    resp = hc.get("/api/bootstrap")
                    return ("GET /api/bootstrap", resp.status_code)
                elif mod == 1:
                    resp = hc.post(
                        "/api/doses/toggle",
                        json={
                            "date": today,
                            "prescription_id": "rx_vitd3",
                            "slot": slots[idx % len(slots)],
                        },
                    )
                    return ("POST /api/doses/toggle", resp.status_code)
                else:
                    resp = hc.post(
                        "/api/drafts",
                        json={
                            "kind": "summary",
                            "member_id": "mem_me",
                            "title": f"Concurrent Draft #{idx}",
                            "payload": {"notes": f"Created by thread {idx}"},
                        },
                    )
                    return ("POST /api/drafts", resp.status_code)

        total_requests = 50
        t_start = time.perf_counter()
        with concurrent.futures.ThreadPoolExecutor(max_workers=25) as pool:
            futures = [pool.submit(worker, i) for i in range(total_requests)]
            results = [f.result() for f in concurrent.futures.as_completed(futures)]
        elapsed_sec = time.perf_counter() - t_start

        throughput = total_requests / elapsed_sec
        statuses = [code for _, code in results]
        failures = [(op, code) for op, code in results if code not in (200, 201)]

        print(
            f"\n[CONCURRENCY] {total_requests} concurrent mixed R/W requests "
            f"(25 workers): elapsed={elapsed_sec:.3f}s | throughput={throughput:.1f} req/sec | "
            f"success={total_requests - len(failures)}/{total_requests}"
        )

        assert len(failures) == 0, f"Concurrent failures detected: {failures}"
        assert all(code in (200, 201) for code in statuses)

        # Verify all concurrent drafts actually persisted cleanly
        drafts = httpx.get(f"{base_url}/api/drafts", timeout=5.0).json()
        expected_created = sum(1 for i in range(total_requests) if i % 3 == 2)
        assert len(drafts) == 1 + expected_created  # 1 seeded + created drafts
    finally:
        server.should_exit = True
        thread.join(timeout=5.0)


def test_security_sqli_path_traversal_upload_limits_mime_and_headers(
    nfr_client: TestClient,
) -> None:
    # 1. Security headers check
    health_res = nfr_client.get("/api/health")
    assert health_res.headers.get("x-content-type-options") == "nosniff"
    assert health_res.headers.get("x-frame-options") == "DENY"
    assert health_res.headers.get("referrer-policy") == "no-referrer"

    # 2. SQL injection attempts in body, query params, and path IDs
    sqli_payloads = [
        "Robert'); DROP TABLE members;--",
        "' OR '1'='1",
        "1; DELETE FROM prescriptions WHERE 1=1;--",
    ]
    for sqli in sqli_payloads:
        # Parameterized POST body should safely store literal text without SQL execution
        r_post = nfr_client.post(
            "/api/members",
            json={"name": sqli, "relation": "Test", "notes": sqli},
        )
        assert r_post.status_code == 201
        assert r_post.json()["name"] == sqli

        # Query filter with SQLi string should return 200 empty list, never 500
        r_query = nfr_client.get("/api/summaries", params={"category": sqli})
        assert r_query.status_code == 200
        assert r_query.json() == []

        # Path ID with SQLi should be cleanly rejected (400/404), never 500
        r_path = nfr_client.get(f"/api/members/{sqli}")
        assert r_path.status_code in (400, 404)

    # Confirm original seeded members are completely intact
    members = nfr_client.get("/api/members").json()
    member_names = {m["name"] for m in members}
    assert {"Priyanka", "Asim Upadhyay", "Rehan Bist", "Durga Parajuli", "Tikaram Upadhyay"}.issubset(member_names)

    # 3. Path traversal attempts against file download endpoint
    traversal_probes = [
        "/api/files/../../etc/passwd",
        "/api/files/..%2F..%2Fetc%2Fpasswd",
        "/api/files/..%5c..%5cwindows%5csystem.ini",
        "/api/files/..%2Fhealth_nfr.db",
    ]
    for probe in traversal_probes:
        resp = nfr_client.get(probe)
        assert resp.status_code in (400, 404), f"Unexpected status {resp.status_code} for {probe}"
        assert "root:" not in resp.text

    # 4. Blocked executable / unsafe MIME types -> HTTP 415
    blocked_mimes = [
        ("malware.exe", "application/x-msdownload"),
        ("exploit.sh", "application/x-sh"),
        ("xss.html", "text/html"),
        ("xss.svg", "image/svg+xml"),
    ]
    for fname, mime in blocked_mimes:
        r_mime = nfr_client.post(
            "/api/files",
            data={"owner_type": "summary", "owner_id": "sum_me_checkup"},
            files={"file": (fname, b"dummy content", mime)},
        )
        assert r_mime.status_code == 415, f"Expected 415 for {mime}, got {r_mime.status_code}"

    # 5. Oversized upload (> 15 MB) -> HTTP 413 and zero leftover disk blobs
    uploads_dir = get_uploads_dir()
    before_files = set(uploads_dir.iterdir())
    oversized_bytes = b"A" * (MAX_UPLOAD_BYTES + 1024)
    r_big = nfr_client.post(
        "/api/files",
        data={"owner_type": "summary", "owner_id": "sum_me_checkup"},
        files={"file": ("too_large.pdf", oversized_bytes, "application/pdf")},
    )
    assert r_big.status_code == 413
    after_files = set(uploads_dir.iterdir())
    assert after_files == before_files, "Oversized upload left orphan file on disk!"


def test_persistence_across_app_restart(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    db_file = tmp_path / "persistent_health.db"
    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(db_file))
    monkeypatch.delenv("HEALTH_APP_SKIP_SEED", raising=False)
    monkeypatch.delenv("HEALTH_APP_UPLOADS_DIR", raising=False)

    today = dt.date.today().isoformat()
    file_content = b"%PDF-1.7 persistent-file-verification-payload"

    # Session 1: Create member, draft, dose log, vitals, auth session, and attached file, then shut down
    with TestClient(create_app()) as client_1:
        member = client_1.post(
            "/api/members",
            json={
                "name": "Jane Doe",
                "relation": "Sister",
                "blood_group": "O-",
                "allergies": ["Peanuts"],
                "notes": "Carries EpiPen",
                "color_idx": 3,
            },
        ).json()
        member_id = member["id"]

        draft = client_1.post(
            "/api/drafts",
            json={
                "kind": "prescription",
                "member_id": member_id,
                "title": "Cetirizine Draft",
                "payload": {"dosage": "10 mg", "slots": ["night"]},
            },
        ).json()
        draft_id = draft["id"]

        uploaded = client_1.post(
            "/api/files",
            data={"owner_type": "draft", "owner_id": draft_id},
            files={"file": ("allergy_plan.pdf", file_content, "application/pdf")},
        ).json()
        file_id = uploaded["id"]

        dose_res = client_1.post(
            "/api/doses/toggle",
            json={"date": today, "prescription_id": "rx_vitd3", "slot": "morning"},
        )
        assert dose_res.status_code == 200

        # Persist both a new vital and a trend update on a seeded vital
        new_vital_res = client_1.post(
            "/api/vitals",
            json={
                "member_id": member_id,
                "label": "Body Weight",
                "value": "64.5",
                "unit": "kg",
                "status": "Healthy",
                "tone": "good",
            },
        )
        assert new_vital_res.status_code == 201
        new_vital_id = new_vital_res.json()["id"]

        bp_update_res = client_1.post(
            "/api/vitals",
            json={
                "member_id": "mem_me",
                "label": "Blood Pressure",
                "value": "125/79",
                "status": "Normal",
                "tone": "good",
            },
        )
        assert bp_update_res.status_code == 200
        expected_bp_history = bp_update_res.json()["history"]
        assert expected_bp_history[-1] == 125

        login_res = client_1.post(
            "/api/auth/login",
            json={"name": "Jane Doe", "country_code": "+977", "phone": "9841000111", "lang": "en"},
        )
        assert login_res.status_code == 200
        auth_token = login_res.json()["token"]
        pref_res = client_1.patch(
            "/api/auth/preferences",
            headers={"Authorization": f"Bearer {auth_token}"},
            json={"lang": "ne"},
        )
        assert pref_res.status_code == 200

    # Session 2: Brand new FastAPI app instance pointing to the same SQLite DB
    with TestClient(create_app()) as client_2:
        boot = client_2.get("/api/bootstrap").json()
        # 5 seeded + 1 created = 6 (no duplicate seeding on restart)
        assert len(boot["members"]) == 6

        persisted_member = client_2.get(f"/api/members/{member_id}").json()
        assert persisted_member["name"] == "Jane Doe"
        assert persisted_member["allergies"] == ["Peanuts"]

        persisted_draft = client_2.get(f"/api/drafts/{draft_id}").json()
        assert persisted_draft["title"] == "Cetirizine Draft"
        assert persisted_draft["payload"]["dosage"] == "10 mg"
        assert len(persisted_draft["files"]) == 1
        assert persisted_draft["files"][0]["id"] == file_id

        dl = client_2.get(f"/api/files/{file_id}")
        assert dl.status_code == 200
        assert dl.content == file_content

        doses = client_2.get(f"/api/doses/{today}").json()["logs"]
        assert any(d["prescription_id"] == "rx_vitd3" and d["slot"] == "morning" for d in doses)

        # Verify persisted vitals and trend history survived restart
        member_vitals = client_2.get("/api/vitals", params={"member_id": member_id}).json()
        assert len(member_vitals) == 1
        assert member_vitals[0]["id"] == new_vital_id
        assert member_vitals[0]["value"] == "64.5"
        assert member_vitals[0]["history"] == [64.5]

        me_bp = next(
            v for v in boot["vitals"] if v["member_id"] == "mem_me" and v["label"] == "Blood Pressure"
        )
        assert me_bp["value"] == "125/79"
        assert me_bp["history"] == expected_bp_history

        me_after_restart = client_2.get(
            "/api/auth/me",
            headers={"Authorization": f"Bearer {auth_token}"},
        )
        assert me_after_restart.status_code == 200
        assert me_after_restart.json()["user"]["phone"] == "+9779841000111"
        assert me_after_restart.json()["user"]["lang"] == "ne"


def test_emergency_and_caregiver_latency_benchmarks(nfr_client: TestClient) -> None:
    endpoints = (
        "/api/emergency/nepal",
        "/api/alerts",
        "/api/medications/overdue?simulate=true",
    )
    # Warm-up
    for endpoint in endpoints:
        for _ in range(5):
            assert nfr_client.get(endpoint).status_code == 200

    for endpoint in endpoints:
        samples_ms: list[float] = []
        for _ in range(100):
            t0 = time.perf_counter()
            res = nfr_client.get(endpoint)
            elapsed_ms = (time.perf_counter() - t0) * 1000.0
            assert res.status_code == 200
            samples_ms.append(elapsed_ms)

        samples_ms.sort()
        p50 = _percentile(samples_ms, 50)
        p95 = _percentile(samples_ms, 95)
        p99 = _percentile(samples_ms, 99)
        print(
            f"\n[PERF] {endpoint} (n=100): "
            f"min={samples_ms[0]:.2f}ms | p50={p50:.2f}ms | p95={p95:.2f}ms | p99={p99:.2f}ms | max={samples_ms[-1]:.2f}ms"
        )
        assert p50 < 20.0, f"{endpoint} p50 latency {p50:.2f}ms exceeded 20ms SLA"
        assert p95 < 50.0, f"{endpoint} p95 latency {p95:.2f}ms exceeded 50ms SLA"
        assert p99 < 100.0, f"{endpoint} p99 latency {p99:.2f}ms exceeded 100ms SLA"


def test_emergency_concurrent_throughput_and_restart_persistence(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    db_file = tmp_path / "health_emergency_nfr.db"
    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(db_file))
    monkeypatch.delenv("HEALTH_APP_SKIP_SEED", raising=False)
    monkeypatch.delenv("HEALTH_APP_UPLOADS_DIR", raising=False)

    app = create_app()
    port = _find_free_port()
    config = uvicorn.Config(app, host="127.0.0.1", port=port, log_level="error")
    server = uvicorn.Server(config)
    thread = threading.Thread(target=server.run, daemon=True)
    thread.start()

    base_url = f"http://127.0.0.1:{port}"
    try:
        deadline = time.time() + 10.0
        while time.time() < deadline:
            try:
                if httpx.get(f"{base_url}/api/health", timeout=1.0).status_code == 200:
                    break
            except httpx.HTTPError:
                time.sleep(0.05)
        else:
            pytest.fail("Uvicorn emergency NFR server failed to start within 10s")

        def worker(idx: int) -> tuple[str, int]:
            with httpx.Client(base_url=base_url, timeout=10.0) as hc:
                mod = idx % 5
                if mod == 0:
                    r = hc.get("/api/emergency/nepal")
                    return ("GET /api/emergency/nepal", r.status_code)
                elif mod == 1:
                    r = hc.post(
                        "/api/emergency/ambulance-sync",
                        json={
                            "member_id": "mem_dad",
                            "latitude": 27.7172 + (idx * 0.0001),
                            "longitude": 85.3240 + (idx * 0.0001),
                            "landmark": f"Kathmandu Point #{idx}",
                        },
                    )
                    return ("POST /api/emergency/ambulance-sync", r.status_code)
                elif mod == 2:
                    r = hc.get("/api/alerts")
                    return ("GET /api/alerts", r.status_code)
                elif mod == 3:
                    r = hc.post(
                        "/api/communications/generate-draft",
                        json={
                            "member_id": "mem_dad",
                            "kind": "missed_dose",
                            "prescription_id": "rx_dad_metformin",
                            "slot": "morning",
                            "tone": "gentle",
                            "lang": "ne" if idx % 2 == 0 else "en",
                            "save_to_drafts": True,
                        },
                    )
                    return ("POST /api/communications/generate-draft", r.status_code)
                else:
                    r = hc.post(
                        "/api/communications",
                        json={
                            "member_id": "mem_mom",
                            "channel": "sms",
                            "tone": "gentle",
                            "lang": "en",
                            "subject": f"Caregiver Check #{idx}",
                            "message": f"Checking in on dose #{idx}",
                            "status": "sent",
                        },
                    )
                    return ("POST /api/communications", r.status_code)

        total_requests = 50
        t0 = time.perf_counter()
        with concurrent.futures.ThreadPoolExecutor(max_workers=25) as pool:
            futures = [pool.submit(worker, i) for i in range(total_requests)]
            results = [f.result() for f in concurrent.futures.as_completed(futures)]
        elapsed_sec = time.perf_counter() - t0
        throughput = total_requests / elapsed_sec
        failures = [(op, code) for op, code in results if code not in (200, 201)]

        print(
            f"\n[CONCURRENCY-EMERGENCY] {total_requests} concurrent R/W emergency/caregiver requests "
            f"(25 workers): elapsed={elapsed_sec:.3f}s | throughput={throughput:.1f} req/sec | "
            f"success={total_requests - len(failures)}/{total_requests}"
        )
        assert len(failures) == 0, f"Concurrent emergency failures: {failures}"
    finally:
        server.should_exit = True
        thread.join(timeout=5.0)

    # Verify all persisted records survive full app restart
    with TestClient(create_app()) as restarted_client:
        dispatches = restarted_client.get("/api/emergency/dispatches").json()
        comms = restarted_client.get("/api/communications").json()
        alerts = restarted_client.get("/api/alerts").json()
        msg_drafts = restarted_client.get("/api/drafts", params={"kind": "message"}).json()

        assert len(dispatches) == 10
        assert len(comms) == 10
        assert len(msg_drafts) == 10
        # 2 seeded + 10 critical ambulance alerts = 12
        assert len(alerts) == 12

