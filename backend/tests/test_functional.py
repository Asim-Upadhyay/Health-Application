"""Functional QA Test Suite for Health App FastAPI Backend.

Covers every endpoint and end-to-end user journey:
- Health & bootstrap seeding (including skip-seed mode)
- Family member CRUD, doctor card, and full cascade deletion (DB + disk blobs)
- Prescription CRUD, active status toggle, and daily dose toggle idempotency/persistence
- Medical summary CRUD and file upload/download byte-for-byte integrity/deletion
- Full Draft Lifecycle: create, update, list, publish to prescription, attach file & publish
  to summary (verifying file transfer), discard draft, and invalid draft publish -> 422
- Backup export & import lossless round-trip (including file attachments)
- 404 and 422 strict validation checks
"""

from __future__ import annotations

import datetime as dt
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app.database import get_uploads_dir
from app.main import create_app


@pytest.fixture()
def client(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    db_file = tmp_path / "health_functional.db"
    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(db_file))
    monkeypatch.delenv("HEALTH_APP_SKIP_SEED", raising=False)
    monkeypatch.delenv("HEALTH_APP_UPLOADS_DIR", raising=False)
    app = create_app()
    with TestClient(app) as test_client:
        yield test_client


def test_health_and_bootstrap_seed(client: TestClient) -> None:
    health_res = client.get("/api/health")
    assert health_res.status_code == 200
    health = health_res.json()
    assert health["status"] == "ok"
    assert health["app"] == "Health App"
    assert isinstance(health["db_ms"], (int, float))
    assert health["db_ms"] >= 0

    boot_res = client.get("/api/bootstrap")
    assert boot_res.status_code == 200
    boot = boot_res.json()
    member_names = {m["name"] for m in boot["members"]}
    assert boot["members"][0]["name"] == "Priyanka"
    assert member_names == {"Priyanka", "Asim Upadhyay", "Rehan Bist", "Durga Parajuli", "Tikaram Upadhyay"}
    assert len(boot["prescriptions"]) >= 3
    assert len(boot["summaries"]) >= 3
    assert len(boot["drafts"]) == 1
    assert isinstance(boot["dose_logs"], list)
    vital_labels = {v["label"] for v in boot["vitals"]}
    assert {"Blood Pressure", "Fasting Sugar", "Heart Rate", "SpO₂"}.issubset(vital_labels)


def test_skip_seed_environment_flag(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(tmp_path / "empty_seed.db"))
    monkeypatch.setenv("HEALTH_APP_SKIP_SEED", "1")
    with TestClient(create_app()) as empty_client:
        boot = empty_client.get("/api/bootstrap").json()
        assert boot["members"] == []
        assert boot["prescriptions"] == []
        assert boot["summaries"] == []
        assert boot["drafts"] == []
        assert boot["dose_logs"] == []
        assert boot["vitals"] == []


def test_member_crud_cascade_and_doctor_card(client: TestClient) -> None:
    # Create
    create_res = client.post(
        "/api/members",
        json={
            "name": "Grandma Lily",
            "relation": "Grandmother",
            "blood_group": "AB+",
            "allergies": ["Latex", "Codeine", "latex"],  # case-insensitive dedupe
            "notes": "Prefers large print instructions",
            "color_idx": 4,
        },
    )
    assert create_res.status_code == 201
    member = create_res.json()
    member_id = member["id"]
    assert member["name"] == "Grandma Lily"
    assert member["allergies"] == ["Latex", "Codeine"]

    # Read
    get_res = client.get(f"/api/members/{member_id}")
    assert get_res.status_code == 200
    assert get_res.json()["blood_group"] == "AB+"

    # Update
    upd_res = client.put(
        f"/api/members/{member_id}",
        json={"notes": "Updated clinic phone: 555-0199", "blood_group": "AB-"},
    )
    assert upd_res.status_code == 200
    assert upd_res.json()["blood_group"] == "AB-"
    assert "555-0199" in upd_res.json()["notes"]

    # Add active Rx, inactive Rx, summary, draft, and attached files for cascade check
    rx_active = client.post(
        "/api/prescriptions",
        json={
            "member_id": member_id,
            "name": "Losartan",
            "dosage": "50 mg",
            "slots": ["morning"],
            "meal_rule": "After breakfast",
            "doctor": "Dr. Lin",
            "active": True,
        },
    ).json()
    rx_inactive = client.post(
        "/api/prescriptions",
        json={
            "member_id": member_id,
            "name": "Old Antibiotic",
            "dosage": "250 mg",
            "slots": ["evening"],
            "active": False,
        },
    ).json()
    summary = client.post(
        "/api/summaries",
        json={
            "member_id": member_id,
            "title": "Annual Geriatric Checkup",
            "category": "Consultation",
            "date": "2026-05-12",
            "provider": "CarePlus Clinic",
            "notes": "Stable vitals.",
        },
    ).json()
    draft = client.post(
        "/api/drafts",
        json={
            "kind": "summary",
            "member_id": member_id,
            "title": "Eye Exam Draft",
            "payload": {"notes": "Waiting for optometrist PDF"},
        },
    ).json()

    # Upload files attached to member's summary and draft
    f1 = client.post(
        "/api/files",
        data={"owner_type": "summary", "owner_id": summary["id"]},
        files={"file": ("checkup.pdf", b"%PDF-1.4 sample content", "application/pdf")},
    )
    assert f1.status_code == 201
    f2 = client.post(
        "/api/files",
        data={"owner_type": "draft", "owner_id": draft["id"]},
        files={"file": ("notes.txt", b"draft eye exam notes", "text/plain")},
    )
    assert f2.status_code == 201

    uploads_dir = get_uploads_dir()
    assert len(list(uploads_dir.iterdir())) == 2

    # Doctor card should include ONLY active prescriptions and recent summaries
    card_res = client.get(f"/api/members/{member_id}/doctor-card")
    assert card_res.status_code == 200
    card = card_res.json()
    assert card["member"]["id"] == member_id
    assert card["blood_group"] == "AB-"
    assert card["allergies"] == ["Latex", "Codeine"]
    assert [r["id"] for r in card["active_prescriptions"]] == [rx_active["id"]]
    assert [s["id"] for s in card["recent_summaries"]] == [summary["id"]]

    # Delete member -> verify full cascade across DB AND disk blobs
    del_res = client.delete(f"/api/members/{member_id}")
    assert del_res.status_code == 200
    assert del_res.json()["deleted"] is True
    assert del_res.json()["files_removed"] == 2

    assert client.get(f"/api/members/{member_id}").status_code == 404
    assert client.get(f"/api/prescriptions/{rx_active['id']}").status_code == 404
    assert client.get(f"/api/prescriptions/{rx_inactive['id']}").status_code == 404
    assert client.get(f"/api/summaries/{summary['id']}").status_code == 404
    assert client.get(f"/api/drafts/{draft['id']}").status_code == 404
    assert client.get(f"/api/files/{f1.json()['id']}").status_code == 404
    assert client.get(f"/api/files/{f2.json()['id']}").status_code == 404
    assert list(uploads_dir.iterdir()) == []


def test_prescription_crud_status_and_daily_doses(client: TestClient) -> None:
    # Create
    res = client.post(
        "/api/prescriptions",
        json={
            "member_id": "mem_me",
            "name": "Omega-3 Fish Oil",
            "dosage": "1000 mg",
            "slots": ["morning", "night", "morning"],  # deduped
            "meal_rule": "With food",
            "doctor": "Dr. Patel",
            "notes": "Store in cool place",
        },
    )
    assert res.status_code == 201
    rx = res.json()
    rx_id = rx["id"]
    assert rx["slots"] == ["morning", "night"]
    assert rx["active"] is True

    # Update
    upd = client.put(
        f"/api/prescriptions/{rx_id}",
        json={"dosage": "1200 mg", "slots": ["morning", "evening"]},
    )
    assert upd.status_code == 200
    assert upd.json()["dosage"] == "1200 mg"
    assert upd.json()["slots"] == ["morning", "evening"]

    # Status toggle via PATCH
    p1 = client.patch(f"/api/prescriptions/{rx_id}/status", json={"active": False})
    assert p1.status_code == 200
    assert p1.json()["active"] is False

    p2 = client.patch(f"/api/prescriptions/{rx_id}/status", json={"active": True})
    assert p2.status_code == 200
    assert p2.json()["active"] is True

    # Daily dose toggle + idempotency + persistence
    today = dt.date.today().isoformat()
    t1 = client.post(
        "/api/doses/toggle",
        json={"date": today, "prescription_id": rx_id, "slot": "morning"},
    )
    assert t1.status_code == 200
    assert t1.json()["taken"] is True
    first_taken_at = t1.json()["taken_at"]
    assert first_taken_at is not None

    # Idempotent explicit taken=True should preserve taken_at
    t_idem = client.post(
        "/api/doses/toggle",
        json={"date": today, "prescription_id": rx_id, "slot": "morning", "taken": True},
    )
    assert t_idem.status_code == 200
    assert t_idem.json()["taken"] is True
    assert t_idem.json()["taken_at"] == first_taken_at

    # Verify via GET /api/doses/{date}
    doses = client.get(f"/api/doses/{today}").json()
    assert doses["date"] == today
    assert any(d["prescription_id"] == rx_id and d["slot"] == "morning" for d in doses["logs"])

    # Toggle off
    t2 = client.post(
        "/api/doses/toggle",
        json={"date": today, "prescription_id": rx_id, "slot": "morning"},
    )
    assert t2.status_code == 200
    assert t2.json()["taken"] is False
    assert t2.json()["taken_at"] is None

    # Idempotent explicit taken=False
    t3 = client.post(
        "/api/doses/toggle",
        json={"date": today, "prescription_id": rx_id, "slot": "morning", "taken": False},
    )
    assert t3.status_code == 200
    assert t3.json()["taken"] is False

    # Mark taken again and delete prescription -> dose logs cascade
    client.post("/api/doses/toggle", json={"date": today, "prescription_id": rx_id, "slot": "evening"})
    del_res = client.delete(f"/api/prescriptions/{rx_id}")
    assert del_res.status_code == 200
    after_doses = client.get(f"/api/doses/{today}").json()["logs"]
    assert not any(d["prescription_id"] == rx_id for d in after_doses)


def test_summary_crud_and_file_upload_download_delete(client: TestClient) -> None:
    create_res = client.post(
        "/api/summaries",
        json={
            "member_id": "mem_mom",
            "title": "Thyroid Panel Q2",
            "category": "Lab Report",
            "date": "2026-04-15",
            "provider": "Quest Labs",
            "notes": "TSH 2.1 mIU/L (normal)",
        },
    )
    assert create_res.status_code == 201
    summary_id = create_res.json()["id"]

    upd_res = client.put(
        f"/api/summaries/{summary_id}",
        json={"notes": "TSH 2.1 mIU/L, Free T4 1.2 ng/dL (normal)"},
    )
    assert upd_res.status_code == 200
    assert "Free T4" in upd_res.json()["notes"]

    # Upload binary payload and verify byte-for-byte download integrity
    binary_payload = bytes(range(256)) * 64  # 16 KB deterministic binary
    up_res = client.post(
        "/api/files",
        data={"owner_type": "summary", "owner_id": summary_id},
        files={"file": ("thyroid_report.pdf", binary_payload, "application/pdf")},
    )
    assert up_res.status_code == 201
    file_meta = up_res.json()
    file_id = file_meta["id"]
    assert file_meta["size_bytes"] == len(binary_payload)
    assert file_meta["mime_type"] == "application/pdf"
    assert file_meta["url"] == f"/api/files/{file_id}"

    # Verify attached to summary
    sum_detail = client.get(f"/api/summaries/{summary_id}").json()
    assert len(sum_detail["files"]) == 1
    assert sum_detail["files"][0]["id"] == file_id

    # Byte-for-byte download
    dl_res = client.get(f"/api/files/{file_id}")
    assert dl_res.status_code == 200
    assert dl_res.content == binary_payload
    assert dl_res.headers["content-type"].startswith("application/pdf")

    # Delete file
    del_file = client.delete(f"/api/files/{file_id}")
    assert del_file.status_code == 200
    assert client.get(f"/api/files/{file_id}").status_code == 404
    assert client.get(f"/api/summaries/{summary_id}").json()["files"] == []

    # Delete summary
    assert client.delete(f"/api/summaries/{summary_id}").status_code == 200
    assert client.get(f"/api/summaries/{summary_id}").status_code == 404


def test_full_draft_lifecycle(client: TestClient) -> None:
    # 1. Save prescription draft -> update -> list -> publish into active prescription
    rx_draft_res = client.post(
        "/api/drafts",
        json={
            "kind": "prescription",
            "member_id": "mem_dad",
            "title": "Magnesium Glycinate",
            "payload": {"dosage": "200 mg"},
        },
    )
    assert rx_draft_res.status_code == 201
    rx_draft_id = rx_draft_res.json()["id"]

    rx_upd = client.put(
        f"/api/drafts/{rx_draft_id}",
        json={
            "title": "Magnesium Glycinate",
            "payload": {
                "member_id": "mem_dad",
                "name": "Magnesium Glycinate",
                "dosage": "400 mg",
                "slots": ["night"],
                "meal_rule": "After dinner",
                "doctor": "Dr. Marcus Chen",
                "notes": "Helps with sleep quality",
                "active": True,
            },
        },
    )
    assert rx_upd.status_code == 200
    assert rx_upd.json()["payload"]["dosage"] == "400 mg"

    draft_list = client.get("/api/drafts", params={"kind": "prescription"}).json()
    assert any(d["id"] == rx_draft_id for d in draft_list)

    pub_rx = client.post(f"/api/drafts/{rx_draft_id}/publish")
    assert pub_rx.status_code == 200
    pub_rx_body = pub_rx.json()
    assert pub_rx_body["published_kind"] == "prescription"
    created_rx = pub_rx_body["record"]
    assert created_rx["name"] == "Magnesium Glycinate"
    assert created_rx["dosage"] == "400 mg"
    assert created_rx["active"] is True
    # Draft removed & prescription persisted
    assert client.get(f"/api/drafts/{rx_draft_id}").status_code == 404
    assert client.get(f"/api/prescriptions/{created_rx['id']}").status_code == 200

    # 2. Save summary draft -> attach file -> publish into summary -> verify file transferred!
    sum_draft_res = client.post(
        "/api/drafts",
        json={
            "kind": "summary",
            "member_id": "mem_me",
            "title": "Dermatology Visit",
            "payload": {
                "category": "Consultation",
                "date": "2026-06-01",
                "provider": "ClearSkin Associates",
                "notes": "Routine mole check - all clear.",
            },
        },
    )
    assert sum_draft_res.status_code == 201
    sum_draft_id = sum_draft_res.json()["id"]

    file_bytes = b"\x89PNG\r\n\x1a\nfake-png-receipt-bytes-1234567890"
    attach_res = client.post(
        "/api/files",
        data={"owner_type": "draft", "owner_id": sum_draft_id},
        files={"file": ("derm_receipt.png", file_bytes, "image/png")},
    )
    assert attach_res.status_code == 201
    attached_file_id = attach_res.json()["id"]

    pub_sum = client.post(f"/api/drafts/{sum_draft_id}/publish")
    assert pub_sum.status_code == 200
    pub_sum_body = pub_sum.json()
    assert pub_sum_body["published_kind"] == "summary"
    created_sum = pub_sum_body["record"]
    assert created_sum["title"] == "Dermatology Visit"
    assert len(created_sum["files"]) == 1
    assert created_sum["files"][0]["id"] == attached_file_id
    assert created_sum["files"][0]["owner_type"] == "summary"
    assert created_sum["files"][0]["owner_id"] == created_sum["id"]
    # Draft removed, file still downloadable byte-for-byte
    assert client.get(f"/api/drafts/{sum_draft_id}").status_code == 404
    dl = client.get(f"/api/files/{attached_file_id}")
    assert dl.status_code == 200
    assert dl.content == file_bytes

    # 3. Discard draft (and verify attached file is cleaned up)
    discard_draft = client.post(
        "/api/drafts",
        json={"kind": "summary", "member_id": "mem_me", "title": "Temp Draft", "payload": {}},
    ).json()
    discard_file = client.post(
        "/api/files",
        data={"owner_type": "draft", "owner_id": discard_draft["id"]},
        files={"file": ("temp.txt", b"discard me", "text/plain")},
    ).json()
    del_draft = client.delete(f"/api/drafts/{discard_draft['id']}")
    assert del_draft.status_code == 200
    assert del_draft.json()["files_removed"] == 1
    assert client.get(f"/api/drafts/{discard_draft['id']}").status_code == 404
    assert client.get(f"/api/files/{discard_file['id']}").status_code == 404

    # 4. Invalid draft publish -> returns 422 and preserves draft
    bad_rx_draft = client.post(
        "/api/drafts",
        json={
            "kind": "prescription",
            "member_id": "mem_me",
            "title": "Incomplete Med",
            "payload": {"dosage": "10 mg"},  # missing required slots
        },
    ).json()
    bad_pub1 = client.post(f"/api/drafts/{bad_rx_draft['id']}/publish")
    assert bad_pub1.status_code == 422
    assert client.get(f"/api/drafts/{bad_rx_draft['id']}").status_code == 200

    bad_sum_draft = client.post(
        "/api/drafts",
        json={
            "kind": "summary",
            "member_id": "mem_me",
            "title": "Bad Date Summary",
            "payload": {"date": "2026-99-99"},
        },
    ).json()
    bad_pub2 = client.post(f"/api/drafts/{bad_sum_draft['id']}/publish")
    assert bad_pub2.status_code == 422
    assert client.get(f"/api/drafts/{bad_sum_draft['id']}").status_code == 200


def test_backup_export_and_import_round_trip(client: TestClient) -> None:
    # Add rich data including a dose log and an attached file
    today = dt.date.today().isoformat()
    client.post(
        "/api/doses/toggle",
        json={"date": today, "prescription_id": "rx_vitd3", "slot": "morning"},
    )
    blob = b"Backup PDF content 0123456789"
    up = client.post(
        "/api/files",
        data={"owner_type": "summary", "owner_id": "sum_me_checkup"},
        files={"file": ("wellness.pdf", blob, "application/pdf")},
    ).json()

    export_res = client.get("/api/backup/export")
    assert export_res.status_code == 200
    snapshot = export_res.json()
    assert snapshot["version"] == 1
    assert len(snapshot["members"]) == 5
    assert len(snapshot["vitals"]) >= 4
    assert len(snapshot["files"]) == 1
    assert snapshot["files"][0]["content_b64"] is not None

    # Mutate database heavily
    client.delete("/api/members/mem_dad")
    client.post("/api/members", json={"name": "Temporary Person", "blood_group": "O-"})
    assert len(client.get("/api/members").json()) == 5
    assert client.get("/api/members/mem_dad").status_code == 404
    assert client.get("/api/vitals", params={"member_id": "mem_dad"}).json() == []

    # Re-import snapshot
    imp_res = client.post("/api/backup/import", json=snapshot)
    assert imp_res.status_code == 200
    counts = imp_res.json()["counts"]
    assert counts["members"] == 5
    assert counts["dose_logs"] == 1
    assert counts["vitals"] == len(snapshot["vitals"])
    assert counts["files"] == 1

    # Verify restored state and downloadable file integrity
    assert client.get("/api/members/mem_dad").status_code == 200
    assert len(client.get("/api/vitals", params={"member_id": "mem_dad"}).json()) == 2
    doses = client.get(f"/api/doses/{today}").json()["logs"]
    assert len(doses) == 1
    dl = client.get(f"/api/files/{up['id']}")
    assert dl.status_code == 200
    assert dl.content == blob


def test_validation_404_and_422_checks(client: TestClient) -> None:
    # Invalid calendar date
    r1 = client.post(
        "/api/summaries",
        json={"member_id": "mem_me", "title": "Lab", "date": "2026-99-99"},
    )
    assert r1.status_code == 422

    r2 = client.get("/api/doses/2026-99-99")
    assert r2.status_code == 422

    # Empty / whitespace title or name
    r3 = client.post(
        "/api/summaries",
        json={"member_id": "mem_me", "title": "   ", "date": "2026-05-01"},
    )
    assert r3.status_code == 422

    r4 = client.post("/api/members", json={"name": "   ", "blood_group": "O+"})
    assert r4.status_code == 422

    # Invalid blood group
    r5 = client.post("/api/members", json={"name": "Alex", "blood_group": "Z+"})
    assert r5.status_code == 422

    # Invalid schedule slot
    r6 = client.post(
        "/api/prescriptions",
        json={"member_id": "mem_me", "name": "Med", "slots": ["midnight"]},
    )
    assert r6.status_code == 422

    # 404 checks on missing resources
    assert client.get("/api/members/mem_does_not_exist").status_code == 404
    assert client.put("/api/members/mem_does_not_exist", json={"name": "X"}).status_code == 404
    assert client.delete("/api/members/mem_does_not_exist").status_code == 404
    assert client.get("/api/prescriptions/rx_missing").status_code == 404
    assert client.patch("/api/prescriptions/rx_missing/status", json={"active": False}).status_code == 404
    assert client.get("/api/summaries/sum_missing").status_code == 404
    assert client.get("/api/drafts/drf_missing").status_code == 404
    assert client.post("/api/drafts/drf_missing/publish").status_code == 404
    assert client.get("/api/files/fil_missing").status_code == 404


def test_auth_login_me_preferences_and_logout(client: TestClient) -> None:
    # 1. Login with Nepal 10-digit mobile (98XXXXXXXX) -> normalized to +97798XXXXXXXX
    r1 = client.post(
        "/api/auth/login",
        json={"name": "  John Doe  ", "phone": "9841234567"},
    )
    assert r1.status_code == 200
    body1 = r1.json()
    token1 = body1["token"]
    assert isinstance(token1, str) and len(token1) >= 32
    user1 = body1["user"]
    assert user1["name"] == "John Doe"
    assert user1["phone"] == "+9779841234567"
    assert user1["lang"] == "en"
    assert user1["auth_provider"] == "phone"

    # 2. GET /api/auth/me with Bearer token
    me1 = client.get("/api/auth/me", headers={"Authorization": f"Bearer {token1}"})
    assert me1.status_code == 200
    assert me1.json()["user"]["id"] == user1["id"]
    assert me1.json()["user"]["phone"] == "+9779841234567"

    # Missing / malformed / unknown Authorization -> 401
    assert client.get("/api/auth/me").status_code == 401
    assert client.get("/api/auth/me", headers={"Authorization": "Basic abc"}).status_code == 401
    assert client.get("/api/auth/me", headers={"Authorization": "Bearer invalid_token"}).status_code == 401

    # 3. PATCH /api/auth/preferences -> switch lang to 'ne'
    pref = client.patch(
        "/api/auth/preferences",
        headers={"Authorization": f"Bearer {token1}"},
        json={"lang": "ne"},
    )
    assert pref.status_code == 200
    assert pref.json()["user"]["lang"] == "ne"

    me_ne = client.get("/api/auth/me", headers={"Authorization": f"Bearer {token1}"})
    assert me_ne.status_code == 200
    assert me_ne.json()["user"]["lang"] == "ne"

    # Invalid lang preference -> 422; unauthenticated -> 401
    assert (
        client.patch(
            "/api/auth/preferences",
            headers={"Authorization": f"Bearer {token1}"},
            json={"lang": "fr"},
        ).status_code
        == 422
    )
    assert client.patch("/api/auth/preferences", json={"lang": "en"}).status_code == 401

    # 4. Re-login with +977 format & Devanagari name -> upserts same user ID and preserves lang
    r2 = client.post(
        "/api/auth/login",
        json={"name": "डा. जोन डो", "phone": "+977 9841-234567"},
    )
    assert r2.status_code == 200
    body2 = r2.json()
    token2 = body2["token"]
    assert token2 != token1
    assert body2["user"]["id"] == user1["id"]
    assert body2["user"]["name"] == "डा. जोन डो"
    assert body2["user"]["phone"] == "+9779841234567"
    assert body2["user"]["lang"] == "ne"

    # 5. Nepal 97XXXXXXXX & international E.164 phone logins
    r_97 = client.post(
        "/api/auth/login",
        json={"name": "Sarah Doe", "phone": "9741234567", "lang": "ne"},
    )
    assert r_97.status_code == 200
    assert r_97.json()["user"]["phone"] == "+9779741234567"
    assert r_97.json()["user"]["lang"] == "ne"

    r_intl = client.post(
        "/api/auth/login",
        json={"name": "Robert Doe", "phone": "+1 (415) 555-2671"},
    )
    assert r_intl.status_code == 200
    assert r_intl.json()["user"]["phone"] == "+14155552671"

    # 6. Logout revokes token1 -> subsequent /me, /preferences, /logout return 401
    out1 = client.post("/api/auth/logout", headers={"Authorization": f"Bearer {token1}"})
    assert out1.status_code == 200
    assert out1.json()["logged_out"] is True

    assert client.get("/api/auth/me", headers={"Authorization": f"Bearer {token1}"}).status_code == 401
    assert (
        client.patch(
            "/api/auth/preferences",
            headers={"Authorization": f"Bearer {token1}"},
            json={"lang": "en"},
        ).status_code
        == 401
    )
    assert client.post("/api/auth/logout", headers={"Authorization": f"Bearer {token1}"}).status_code == 401

    # Other session token2 remains valid until revoked
    assert client.get("/api/auth/me", headers={"Authorization": f"Bearer {token2}"}).status_code == 200
    assert client.post("/api/auth/logout", headers={"Authorization": f"Bearer {token2}"}).status_code == 200
    assert client.get("/api/auth/me", headers={"Authorization": f"Bearer {token2}"}).status_code == 401


def test_auth_login_strict_validation(client: TestClient) -> None:
    # Invalid phone numbers -> 422
    invalid_phones = [
        "123",
        "123456789",
        "not-a-phone",
        "9841abc567",
        "9612345678",  # local non-98/97 without '+'
        "+977981234567",  # Nepal mobile missing a digit (12 total)
        "+9771234567890",  # Nepal country code but not 98/97 mobile
        "+0123456789",  # E.164 cannot start with 0
        "+1234567890123456",  # 16 digits exceeds E.164 max 15
        "",
        "   ",
    ]
    for bad_phone in invalid_phones:
        resp = client.post(
            "/api/auth/login",
            json={"name": "Valid User", "phone": bad_phone},
        )
        assert resp.status_code == 422, f"Expected 422 for phone={bad_phone!r}, got {resp.status_code}"

    # Invalid names -> 422
    invalid_names = [
        "12345",  # digits-only
        "9841234567",  # digits-only
        "User123",  # digits disallowed
        "०१२३४५",  # Devanagari digits disallowed
        "<script>alert(1)</script>",  # script tag
        "<b>Ram</b>",  # HTML tag
        "A",  # too short (< 2)
        "A" * 61,  # too long (> 60)
        "   ",  # whitespace only
        "---",  # punctuation only, no letters
        "...",  # dots only, no letters
        "Ram; DROP TABLE users;",  # disallowed symbols
    ]
    for bad_name in invalid_names:
        resp = client.post(
            "/api/auth/login",
            json={"name": bad_name, "phone": "9841234567"},
        )
        assert resp.status_code == 422, f"Expected 422 for name={bad_name!r}, got {resp.status_code}"

    # Invalid language -> 422
    bad_lang = client.post(
        "/api/auth/login",
        json={"name": "Valid User", "phone": "9841234567", "lang": "es"},
    )
    assert bad_lang.status_code == 422


def test_pwa_root_asset_serving_and_no_shadowing(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    # 1. Verify default ../web/index.html + /docs + /api/* are never shadowed
    db_file_1 = tmp_path / "pwa_default.db"
    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(db_file_1))
    monkeypatch.delenv("HEALTH_APP_WEB_DIR", raising=False)
    with TestClient(create_app()) as default_client:
        root_res = default_client.get("/")
        assert root_res.status_code == 200
        assert "text/html" in root_res.headers["content-type"]

        docs_res = default_client.get("/docs")
        assert docs_res.status_code == 200
        assert "swagger" in docs_res.text.lower()

        openapi_res = default_client.get("/openapi.json")
        assert openapi_res.status_code == 200
        assert "/api/auth/login" in openapi_res.json()["paths"]

        assert default_client.get("/api/health").status_code == 200
        assert default_client.get("/api/does-not-exist").status_code == 404

    # 2. Verify all PWA root assets with exact MIME types & headers from web directory
    web_dir = tmp_path / "web"
    web_dir.mkdir()
    (web_dir / "index.html").write_text("<!doctype html><html><body>Health App</body></html>", encoding="utf-8")
    (web_dir / "manifest.webmanifest").write_text('{"name":"Health App","short_name":"Health"}', encoding="utf-8")
    (web_dir / "sw.js").write_text("self.addEventListener('fetch', () => {});", encoding="utf-8")
    png_stub = b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR"
    (web_dir / "icon-192.png").write_bytes(png_stub + b"192")
    (web_dir / "icon-512.png").write_bytes(png_stub + b"512")
    (web_dir / "icon.svg").write_text('<svg xmlns="http://www.w3.org/2000/svg"></svg>', encoding="utf-8")

    db_file_2 = tmp_path / "pwa_assets.db"
    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(db_file_2))
    monkeypatch.setenv("HEALTH_APP_WEB_DIR", str(web_dir))

    with TestClient(create_app()) as pwa_client:
        r_index = pwa_client.get("/")
        assert r_index.status_code == 200
        assert r_index.headers["content-type"].startswith("text/html")
        assert "Health App" in r_index.text

        r_manifest = pwa_client.get("/manifest.webmanifest")
        assert r_manifest.status_code == 200
        assert r_manifest.headers["content-type"].startswith("application/manifest+json")
        assert r_manifest.json()["name"] == "Health App"

        r_sw = pwa_client.get("/sw.js")
        assert r_sw.status_code == 200
        assert r_sw.headers["content-type"].startswith("application/javascript")
        assert r_sw.headers.get("service-worker-allowed") == "/"
        assert r_sw.headers.get("cache-control") == "no-cache"
        assert "addEventListener" in r_sw.text

        r_192 = pwa_client.get("/icon-192.png")
        assert r_192.status_code == 200
        assert r_192.headers["content-type"].startswith("image/png")
        assert r_192.content == png_stub + b"192"

        r_512 = pwa_client.get("/icon-512.png")
        assert r_512.status_code == 200
        assert r_512.headers["content-type"].startswith("image/png")
        assert r_512.content == png_stub + b"512"

        r_svg = pwa_client.get("/icon.svg")
        assert r_svg.status_code == 200
        assert r_svg.headers["content-type"].startswith("image/svg+xml")
        assert "<svg" in r_svg.text

        # Ensure /api/* and /docs are still unshadowed
        assert pwa_client.get("/api/health").status_code == 200
        assert pwa_client.get("/docs").status_code == 200
        assert pwa_client.get("/api/not-a-real-route").status_code == 404


def test_auth_country_code_normalization_and_validation(client: TestClient) -> None:
    # Valid combinations of country_code + local digits or full E.164
    valid_cases = [
        ("+977", "9841234567", "+9779841234567"),
        ("+977", "9741-234-567", "+9779741234567"),
        ("+1", "(415) 555-2671", "+14155552671"),
        ("1", "212-555-0199", "+12125550199"),
        ("+91", "98765 43210", "+919876543210"),
        ("+44", "7911 123456", "+447911123456"),
        ("+61", "412 345 678", "+61412345678"),
        ("+971", "50 123 4567", "+971501234567"),
        ("+1", "+1 (415) 555-2671", "+14155552671"),
        ("+91", "+91 98765-43210", "+919876543210"),
        (None, "9801234567", "+9779801234567"),
    ]
    for cc, raw_phone, expected_e164 in valid_cases:
        payload = {"name": "John Doe", "phone": raw_phone}
        if cc is not None:
            payload["country_code"] = cc
        resp = client.post("/api/auth/login", json=payload)
        assert resp.status_code == 200, (
            f"Expected 200 for country_code={cc!r}, phone={raw_phone!r}, got {resp.status_code}: {resp.text}"
        )
        assert resp.json()["user"]["phone"] == expected_e164

    # Invalid country_code or per-country phone digit rules -> 422
    invalid_cases = [
        ("", "9841234567"),
        ("+0", "4155552671"),
        ("+01", "4155552671"),
        ("+1234", "4155552671"),
        ("abc", "4155552671"),
        ("+977", "9612345678"),  # Nepal mobile must start with 98 or 97
        ("+977", "984123456"),  # Nepal mobile must be 10 digits
        ("+977", "98412345678"),  # 11 digits invalid for Nepal
        ("+1", "123456"),  # < 7 subscriber digits and < 10 total
        ("+1", "12345678"),  # total 9 digits < 10 E.164 minimum
        ("+1", "123456789012345"),  # total 16 digits > 15 E.164 maximum
        ("+91", "123456"),  # < 7 subscriber digits
        ("+91", "12345678901234"),  # total 16 digits > 15
        ("+971", "123456"),  # < 7 subscriber digits
        ("+91", "98765abc10"),  # letters in phone
    ]
    for cc, raw_phone in invalid_cases:
        resp = client.post(
            "/api/auth/login",
            json={"name": "Sarah Doe", "country_code": cc, "phone": raw_phone},
        )
        assert resp.status_code == 422, (
            f"Expected 422 for country_code={cc!r}, phone={raw_phone!r}, got {resp.status_code}"
        )


def test_vitals_crud_trend_history_and_cascade(client: TestClient) -> None:
    # 1. List starter vitals and filter by member_id
    all_vitals = client.get("/api/vitals")
    assert all_vitals.status_code == 200
    assert len(all_vitals.json()) >= 4

    me_vitals = client.get("/api/vitals", params={"member_id": "mem_me"}).json()
    assert {v["label"] for v in me_vitals} == {
        "Blood Pressure",
        "Fasting Sugar",
        "Heart Rate",
        "SpO₂",
    }

    # 2. Update existing seeded Blood Pressure via POST /api/vitals -> appends systolic numeric point
    bp_before = next(v for v in me_vitals if v["label"] == "Blood Pressure")
    bp_upd = client.post(
        "/api/vitals",
        json={
            "member_id": "mem_me",
            "label": "Blood Pressure",
            "value": "124/80",
            "status": "Normal",
            "tone": "good",
        },
    )
    assert bp_upd.status_code == 200
    bp_after = bp_upd.json()
    assert bp_after["id"] == bp_before["id"]
    assert bp_after["value"] == "124/80"
    assert bp_after["unit"] == "mmHg"  # preserved when omitted
    assert bp_after["history"] == bp_before["history"] + [124]

    # 3. Create new vital for Robert Doe -> 201 and initializes numeric history
    create_res = client.post(
        "/api/vitals",
        json={
            "member_id": "mem_dad",
            "label": "Body Temperature",
            "value": "98.6",
            "unit": "°F",
            "status": "Normal",
            "tone": "good",
        },
    )
    assert create_res.status_code == 201
    temp_v = create_res.json()
    temp_id = temp_v["id"]
    assert temp_v["history"] == [98.6]

    # 4. Upsert same vital (case-insensitive label match) -> 200 and appends trend point
    upd_temp = client.post(
        "/api/vitals",
        json={
            "member_id": "mem_dad",
            "label": "body temperature",
            "value": "99.4",
            "status": "Mild Fever",
            "tone": "warn",
        },
    )
    assert upd_temp.status_code == 200
    assert upd_temp.json()["id"] == temp_id
    assert upd_temp.json()["unit"] == "°F"
    assert upd_temp.json()["tone"] == "warn"
    assert upd_temp.json()["history"] == [98.6, 99.4]

    # 5. Validation & 404 checks
    assert (
        client.post(
            "/api/vitals",
            json={"member_id": "mem_does_not_exist", "label": "Weight", "value": "70"},
        ).status_code
        == 404
    )
    assert (
        client.post(
            "/api/vitals",
            json={"member_id": "mem_me", "label": "Weight", "value": "70", "tone": "neon"},
        ).status_code
        == 422
    )
    assert (
        client.post(
            "/api/vitals",
            json={"member_id": "mem_me", "label": "   ", "value": "70"},
        ).status_code
        == 422
    )

    # 6. Delete vital -> 200, second delete -> 404
    del_res = client.delete(f"/api/vitals/{temp_id}")
    assert del_res.status_code == 200
    assert del_res.json() == {"deleted": True, "id": temp_id}
    assert client.delete(f"/api/vitals/{temp_id}").status_code == 404

    # 7. Deleting a member cascades deletion of their vitals
    temp_member = client.post(
        "/api/members",
        json={"name": "Jane Doe", "relation": "Other", "blood_group": "O+"},
    ).json()
    v_cascade = client.post(
        "/api/vitals",
        json={"member_id": temp_member["id"], "label": "Heart Rate", "value": "74", "unit": "bpm"},
    ).json()
    assert client.delete(f"/api/members/{temp_member['id']}").status_code == 200
    assert client.get("/api/vitals", params={"member_id": temp_member["id"]}).json() == []
    assert client.delete(f"/api/vitals/{v_cascade['id']}").status_code == 404


def test_nepal_emergency_directory_and_blood_compatibility(client: TestClient) -> None:
    res = client.get("/api/emergency/nepal")
    assert res.status_code == 200
    data = res.json()
    assert data["country"] == "Nepal"
    assert data["country_code"] == "+977"

    hotline_numbers = {h["number"] for h in data["hotlines"]}
    assert {"102", "100", "101", "103", "1115", "+977-9801904640", "+977-9801904643"}.issubset(
        hotline_numbers
    )

    blood_bank_phones = {b["phone"] for b in data["blood_banks"]}
    assert "+977-1-4288485" in blood_bank_phones

    hams = data["hospitals"][0]
    assert hams["id"] == "hams"
    assert hams["name"] == "HAMS Hospital (Hospital for Advanced Medicine & Surgery)"
    assert hams["location"] == "Dhumbarahi, Kathmandu"
    assert hams["phone"] == "+977-1-4377404"
    assert hams["alt_phone"] == "+977-1-4377704"
    assert hams["ambulance_phone"] == "+977-9801904640"
    assert hams["heli_rescue_phone"] == "+977-9801904643"
    assert hams["services"] == "24/7 ER, Ground Ambulance & Heli Rescue"
    assert hams["emergency_24x7"] is True

    hospital_phones = {h["phone"] for h in data["hospitals"]}
    assert {
        "+977-1-4377404",
        "+977-1-4412303",
        "+977-1-4221119",
        "+977-1-5522266",
        "+977-1-5970032",
        "+977-1-5159266",
    }.issubset(hospital_phones)

    matrix = data["blood_compatibility"]
    all_groups = {"O-", "O+", "A-", "A+", "B-", "B+", "AB-", "AB+"}
    assert set(matrix.keys()) == all_groups
    assert matrix["O-"]["can_receive_from"] == ["O-"]
    assert set(matrix["O-"]["can_donate_to"]) == all_groups
    assert set(matrix["AB+"]["can_receive_from"]) == all_groups
    assert matrix["AB+"]["can_donate_to"] == ["AB+"]
    assert set(matrix["B+"]["can_receive_from"]) == {"O-", "O+", "B-", "B+"}
    assert set(matrix["B+"]["can_donate_to"]) == {"B+", "AB+"}


def test_ambulance_gps_sync_dispatch_lifecycle_and_validation(client: TestClient) -> None:
    # Sync ambulance GPS with auto SOS draft in Nepali
    sync_res = client.post(
        "/api/emergency/ambulance-sync",
        json={
            "member_id": "mem_dad",
            "latitude": 27.7172,
            "longitude": 85.324,
            "accuracy_m": 12.5,
            "landmark": "Near Patan Hospital Gate",
            "notes": "Chest discomfort, conscious",
            "create_sos_draft": True,
            "lang": "ne",
        },
    )
    assert sync_res.status_code == 201
    dispatch = sync_res.json()
    dispatch_id = dispatch["id"]
    assert dispatch["member_id"] == "mem_dad"
    assert dispatch["member_name"] == "Tikaram Upadhyay"
    assert dispatch["blood_group"] == "B+"
    assert dispatch["ambulance_number"] == "102"
    assert dispatch["status"] == "dispatched"
    assert dispatch["eta_minutes"] == 7
    assert dispatch["maps_url"] == "https://maps.google.com/?q=27.7172,85.324"
    assert dispatch["alert_id"] is not None
    assert dispatch["draft_id"] is not None

    # Verify critical alert was automatically created
    alerts = client.get("/api/alerts", params={"category": "ambulance", "severity": "critical"}).json()
    auto_alert = next((a for a in alerts if a["id"] == dispatch["alert_id"]), None)
    assert auto_alert is not None
    assert auto_alert["severity"] == "critical"
    assert "maps.google.com/?q=27.7172,85.324" in auto_alert["message"]

    # Verify SOS draft was automatically persisted
    sos_draft_res = client.get(f"/api/drafts/{dispatch['draft_id']}")
    assert sos_draft_res.status_code == 200
    sos_draft = sos_draft_res.json()
    assert sos_draft["kind"] == "sos"
    assert "Tikaram Upadhyay" in sos_draft["payload"]["message"]
    assert "27.7172,85.324" in sos_draft["payload"]["message"]

    # List dispatches & update lifecycle status
    listed = client.get("/api/emergency/dispatches", params={"member_id": "mem_dad"}).json()
    assert any(d["id"] == dispatch_id for d in listed)

    patch_res = client.patch(
        f"/api/emergency/dispatches/{dispatch_id}",
        json={"status": "en_route", "eta_minutes": 4, "notes": "Ambulance crossing Thapathali"},
    )
    assert patch_res.status_code == 200
    assert patch_res.json()["status"] == "en_route"
    assert patch_res.json()["eta_minutes"] == 4

    arrived_res = client.patch(
        f"/api/emergency/dispatches/{dispatch_id}",
        json={"status": "arrived", "eta_minutes": 0},
    )
    assert arrived_res.status_code == 200
    assert arrived_res.json()["status"] == "arrived"

    # Strict lat/lng and error validation -> 422 / 404
    for bad_coords in [
        {"latitude": 95.0, "longitude": 85.324},
        {"latitude": -91.0, "longitude": 85.324},
        {"latitude": 27.7, "longitude": 181.0},
        {"latitude": 27.7, "longitude": -181.0},
    ]:
        bad_res = client.post("/api/emergency/ambulance-sync", json=bad_coords)
        assert bad_res.status_code == 422

    assert (
        client.post(
            "/api/emergency/ambulance-sync",
            json={"member_id": "mem_unknown", "latitude": 27.7, "longitude": 85.3},
        ).status_code
        == 404
    )
    assert (
        client.patch(
            "/api/emergency/dispatches/amb_missing",
            json={"status": "cancelled"},
        ).status_code
        == 404
    )


def test_alerts_crud_read_and_read_all(client: TestClient) -> None:
    # Seeded DB includes 2 initial alerts
    boot = client.get("/api/bootstrap").json()
    assert len(boot["alerts"]) == 2
    assert any("Tikaram Upadhyay" in a["title"] and "Metformin" in a["title"] for a in boot["alerts"])
    assert any(a["category"] == "system" for a in boot["alerts"])

    # Create a new alert
    create_res = client.post(
        "/api/alerts",
        json={
            "member_id": "mem_mom",
            "category": "refill",
            "severity": "medium",
            "title": "Refill Reminder: Amlodipine 5 mg",
            "message": "3 days of tablets remaining for Sarah Doe.",
            "action_type": "open_prescriptions",
            "action_payload": {"prescription_id": "rx_amlodipine"},
        },
    )
    assert create_res.status_code == 201
    created = create_res.json()
    alert_id = created["id"]
    assert created["is_read"] is False
    assert created["action_payload"]["prescription_id"] == "rx_amlodipine"

    # Mark single alert read (without body)
    read_res = client.patch(f"/api/alerts/{alert_id}/read")
    assert read_res.status_code == 200
    assert read_res.json()["is_read"] is True

    unread = client.get("/api/alerts", params={"unread_only": True}).json()
    assert all(a["id"] != alert_id for a in unread)
    assert len(unread) == 2

    # Mark all read
    read_all = client.post("/api/alerts/read-all")
    assert read_all.status_code == 200
    assert read_all.json()["updated"] == 2
    assert read_all.json()["all_read"] is True
    assert client.get("/api/alerts", params={"unread_only": True}).json() == []

    # Delete alert
    del_res = client.delete(f"/api/alerts/{alert_id}")
    assert del_res.status_code == 200
    assert del_res.json() == {"deleted": True, "id": alert_id}
    assert client.delete(f"/api/alerts/{alert_id}").status_code == 404

    # Validation checks
    assert (
        client.post(
            "/api/alerts",
            json={"title": "   ", "message": "Empty title test"},
        ).status_code
        == 422
    )
    assert (
        client.post(
            "/api/alerts",
            json={"member_id": "mem_missing", "title": "Test", "message": "Missing member"},
        ).status_code
        == 404
    )


def test_overdue_medications_monitoring_and_resolution(client: TestClient) -> None:
    res = client.get("/api/medications/overdue", params={"simulate": True})
    assert res.status_code == 200
    body = res.json()
    assert body["simulated"] is True
    assert body["count"] >= 4
    items = body["items"]

    dad_met = next(
        (i for i in items if i["member_id"] == "mem_dad" and i["prescription_id"] == "rx_dad_metformin"),
        None,
    )
    assert dad_met is not None
    assert dad_met["member_name"] == "Tikaram Upadhyay"
    assert dad_met["member_phone"] == "+977-9801000004"
    assert dad_met["blood_group"] == "B+"
    assert dad_met["med_name"] == "Metformin"
    assert dad_met["dosage"] == "500 mg"
    assert dad_met["slot"] == "morning"
    assert dad_met["scheduled_time"] == "08:00"
    assert "Metformin" in dad_met["suggested_draft_en"]
    assert "Metformin" in dad_met["suggested_draft_ne"]

    # Logging the dose resolves the overdue item immediately
    today = dt.date.today().isoformat()
    toggle_res = client.post(
        "/api/doses/toggle",
        json={"date": today, "prescription_id": "rx_dad_metformin", "slot": "morning", "taken": True},
    )
    assert toggle_res.status_code == 200

    after_items = client.get(
        "/api/medications/overdue",
        params={"simulate": True, "member_id": "mem_dad"},
    ).json()["items"]
    assert not any(
        i["prescription_id"] == "rx_dad_metformin" and i["slot"] == "morning" for i in after_items
    )

    # Invalid date -> 422
    assert client.get("/api/medications/overdue", params={"date": "2026-13-45"}).status_code == 422


def test_auto_draft_messages_bilingual_and_communication_logs(client: TestClient) -> None:
    # 1. English missed_dose auto-draft persisted into drafts
    d_en = client.post(
        "/api/communications/generate-draft",
        json={
            "member_id": "mem_dad",
            "kind": "missed_dose",
            "prescription_id": "rx_dad_metformin",
            "slot": "morning",
            "tone": "gentle",
            "lang": "en",
            "save_to_drafts": True,
        },
    )
    assert d_en.status_code == 200
    en_body = d_en.json()
    assert en_body["draft_id"] is not None
    assert en_body["lang"] == "en"
    assert en_body["tone"] == "gentle"
    assert en_body["recipient_phone"] == "+977-9801000004"
    assert "Metformin" in en_body["message"]
    assert en_body["whatsapp_url"].startswith("https://wa.me/9779801000004?text=")
    assert en_body["sms_url"].startswith("sms:+9779801000004?body=")

    # Persisted under drafts with kind='message'
    msg_drafts = client.get("/api/drafts", params={"kind": "message"}).json()
    assert any(d["id"] == en_body["draft_id"] for d in msg_drafts)

    # 2. Nepali missed_dose urgent auto-draft without saving
    d_ne = client.post(
        "/api/communications/generate-draft",
        json={
            "member_id": "mem_dad",
            "kind": "missed_dose",
            "prescription_id": "rx_dad_metformin",
            "slot": "morning",
            "tone": "urgent",
            "lang": "ne",
            "save_to_drafts": False,
        },
    )
    assert d_ne.status_code == 200
    ne_body = d_ne.json()
    assert ne_body["draft_id"] is None
    assert ne_body["lang"] == "ne"
    assert "औषधि" in ne_body["message"]

    # 3. Blood request draft includes blood group compatibility & Red Cross blood bank
    d_blood = client.post(
        "/api/communications/generate-draft",
        json={
            "member_id": "mem_dad",
            "kind": "blood_request",
            "tone": "urgent",
            "lang": "en",
            "landmark": "TUTH Maharajgunj Emergency Ward",
            "save_to_drafts": True,
        },
    )
    assert d_blood.status_code == 200
    blood_body = d_blood.json()
    assert "B+" in blood_body["message"]
    assert "O-" in blood_body["message"]
    assert "+977-1-4288485" in blood_body["message"]
    assert "TUTH Maharajgunj" in blood_body["message"]

    # 4. SOS draft in Nepali with GPS link persisted as kind='sos'
    d_sos = client.post(
        "/api/communications/generate-draft",
        json={
            "member_id": "mem_mom",
            "kind": "sos",
            "tone": "sos",
            "lang": "ne",
            "landmark": "Patan Hospital",
            "latitude": 27.6683,
            "longitude": 85.3206,
            "save_to_drafts": True,
        },
    )
    assert d_sos.status_code == 200
    sos_body = d_sos.json()
    assert sos_body["draft_id"] is not None
    assert "B+" in sos_body["message"]
    assert "Sulfa drugs" in sos_body["message"]
    assert "https://maps.google.com/?q=27.6683,85.3206" in sos_body["message"]
    sos_drafts = client.get("/api/drafts", params={"kind": "sos"}).json()
    assert any(d["id"] == sos_body["draft_id"] for d in sos_drafts)

    # 5. Log caregiver communication via POST /api/communications (with optional info alert)
    alerts_before = len(client.get("/api/alerts").json())
    comm_res = client.post(
        "/api/communications",
        json={
            "member_id": "mem_dad",
            "channel": "whatsapp",
            "tone": "gentle",
            "lang": "en",
            "subject": en_body["subject"],
            "message": en_body["message"],
            "status": "sent",
            "prescription_id": "rx_dad_metformin",
            "create_alert": True,
        },
    )
    assert comm_res.status_code == 201
    comm = comm_res.json()
    assert comm["member_name"] == "Tikaram Upadhyay"
    assert comm["recipient_phone"] == "+977-9801000004"
    assert comm["channel"] == "whatsapp"
    assert comm["status"] == "sent"

    comms = client.get("/api/communications", params={"member_id": "mem_dad", "channel": "whatsapp"}).json()
    assert any(c["id"] == comm["id"] for c in comms)
    assert len(client.get("/api/alerts").json()) == alerts_before + 1

    boot = client.get("/api/bootstrap").json()
    assert any(c["id"] == comm["id"] for c in boot["communications"])

    # Validation checks
    assert (
        client.post(
            "/api/communications/generate-draft",
            json={"member_id": "mem_dad", "kind": "sos", "latitude": 123.0, "longitude": 85.0},
        ).status_code
        == 422
    )
    assert (
        client.post(
            "/api/communications",
            json={"channel": "sms", "message": "   "},
        ).status_code
        == 422
    )


def test_member_nepal_contacts_and_idempotent_legacy_migration(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    import sqlite3

    # Verify seeded members have neutral Nepal contacts
    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(tmp_path / "fresh_contacts.db"))
    monkeypatch.delenv("HEALTH_APP_SKIP_SEED", raising=False)
    with TestClient(create_app()) as c:
        members = {m["id"]: m for m in c.get("/api/members").json()}
        assert members["mem_me"]["phone"] == "+977-9801000001"
        assert members["mem_me"]["emergency_contact_name"] == "Rehan Bist"
        assert members["mem_me"]["emergency_contact_phone"] == "+977-9801000002"
        assert members["mem_mom"]["phone"] == "+977-9801000003"
        assert members["mem_dad"]["phone"] == "+977-9801000004"

        upd = c.put(
            "/api/members/mem_dad",
            json={"phone": "+977-9801000099", "emergency_contact_phone": "+977-9801000088"},
        )
        assert upd.status_code == 200
        assert upd.json()["phone"] == "+977-9801000099"
        assert upd.json()["emergency_contact_phone"] == "+977-9801000088"

    # Simulate legacy DB missing phone/ICE columns and old drafts CHECK constraint
    legacy_db = tmp_path / "legacy_schema.db"
    conn = sqlite3.connect(str(legacy_db))
    conn.executescript(
        """
        CREATE TABLE _meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
        INSERT INTO _meta VALUES ('seeded', '1');
        CREATE TABLE members (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            relation TEXT NOT NULL DEFAULT '',
            blood_group TEXT NOT NULL DEFAULT '',
            allergies_json TEXT NOT NULL DEFAULT '[]',
            notes TEXT NOT NULL DEFAULT '',
            color_idx INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
        );
        INSERT INTO members VALUES ('mem_legacy', 'John Doe', 'Self', 'O+', '[]', '', 0, '2026-01-01T00:00:00Z');
        CREATE TABLE drafts (
            id TEXT PRIMARY KEY,
            kind TEXT NOT NULL CHECK (kind IN ('prescription', 'summary')),
            member_id TEXT,
            title TEXT NOT NULL DEFAULT '',
            payload_json TEXT NOT NULL DEFAULT '{}',
            updated_at TEXT NOT NULL
        );
        INSERT INTO drafts VALUES ('drf_old', 'summary', 'mem_legacy', 'Old Draft', '{}', '2026-01-01T00:00:00Z');
        """
    )
    conn.commit()
    conn.close()

    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(legacy_db))
    with TestClient(create_app()) as migrated_client:
        m = migrated_client.get("/api/members/mem_legacy")
        assert m.status_code == 200
        assert m.json()["phone"] == ""
        assert m.json()["emergency_contact_name"] == ""
        assert m.json()["emergency_contact_phone"] == ""

        # Drafts table should now accept 'message' and 'sos' kinds while preserving old draft
        assert migrated_client.get("/api/drafts/drf_old").status_code == 200
        sos_res = migrated_client.post(
            "/api/drafts",
            json={"kind": "sos", "member_id": "mem_legacy", "title": "SOS Test", "payload": {"msg": "help"}},
        )
        assert sos_res.status_code == 201


def test_unified_seed_blood_groups_allergies_and_supply_days(client: TestClient) -> None:
    boot = client.get("/api/bootstrap").json()
    members = {m["id"]: m for m in boot["members"]}

    assert members["mem_me"]["name"] == "Asim Upadhyay"
    assert members["mem_me"]["blood_group"] == "B+"
    assert members["mem_me"]["allergies"] == ["Penicillin"]

    assert members["mem_mom"]["name"] == "Durga Parajuli"
    assert members["mem_mom"]["blood_group"] == "B+"
    assert members["mem_mom"]["allergies"] == ["Sulfa drugs"]

    assert members["mem_dad"]["name"] == "Tikaram Upadhyay"
    assert members["mem_dad"]["blood_group"] == "B+"
    assert members["mem_dad"]["allergies"] == []

    rxs = {r["id"]: r for r in boot["prescriptions"]}
    # One prescription seeded at 4 days remaining to trigger Low Supply / Refill UI immediately
    assert rxs["rx_amlodipine"]["supply_days"] == 4
    assert rxs["rx_amlodipine"]["refill_threshold"] == 7
    # Remaining seeded prescriptions between 24 and 30 days
    for other_id in ("rx_vitd3", "rx_metformin", "rx_dad_metformin", "rx_atorvastatin"):
        assert 24 <= rxs[other_id]["supply_days"] <= 30
        assert rxs[other_id]["refill_threshold"] == 7


def test_clinical_allergy_check_direct_and_cross_reactivity(client: TestClient) -> None:
    # 1. John Doe (Penicillin allergy) + Amoxicillin -> cross-reactivity conflict detected
    res_amox = client.post(
        "/api/clinical/allergy-check",
        json={"member_id": "mem_me", "medicine_name": "Amoxicillin 500mg"},
    )
    assert res_amox.status_code == 200
    body_amox = res_amox.json()
    assert body_amox["safe"] is False
    assert len(body_amox["warnings"]) == 1
    assert body_amox["warnings"][0]["allergy"] == "Penicillin"
    assert body_amox["warnings"][0]["match_type"] == "cross_reactivity"
    assert "Penicillin" in body_amox["warnings"][0]["drug_class"]

    # 2. Direct match: Penicillin VK -> direct critical conflict
    res_direct = client.post(
        "/api/clinical/allergy-check",
        json={"member_id": "mem_me", "medicine_name": "Penicillin VK"},
    )
    assert res_direct.status_code == 200
    assert res_direct.json()["safe"] is False
    assert res_direct.json()["warnings"][0]["match_type"] == "direct"

    # 3. Safe medication: John Doe + Vitamin D3 -> safe
    res_safe = client.post(
        "/api/clinical/allergy-check",
        json={"member_id": "mem_me", "medicine_name": "Vitamin D3"},
    )
    assert res_safe.status_code == 200
    assert res_safe.json()["safe"] is True
    assert res_safe.json()["warnings"] == []

    # 4. Sarah Doe (Sulfa drugs) + Bactrim / Sulfamethoxazole -> conflict
    for sulfa_med in ("Bactrim DS", "Sulfamethoxazole", "Cotrimoxazole", "Sulfasalazine"):
        r = client.post(
            "/api/clinical/allergy-check",
            json={"member_id": "mem_mom", "medicine_name": sulfa_med},
        )
        assert r.status_code == 200
        assert r.json()["safe"] is False, f"Expected Sulfa conflict for {sulfa_med}"

    # 5. NSAID / Aspirin cross-reactivity
    nsaid_member = client.post(
        "/api/members",
        json={"name": "Alex Doe", "blood_group": "O-", "allergies": ["Aspirin"]},
    ).json()
    for nsaid_med in ("Ibuprofen 400mg", "Naproxen", "Diclofenac", "Ketorolac"):
        r = client.post(
            "/api/clinical/allergy-check",
            json={"member_id": nsaid_member["id"], "medicine_name": nsaid_med},
        )
        assert r.status_code == 200
        assert r.json()["safe"] is False, f"Expected NSAID conflict for {nsaid_med}"

    # 6. Robert Doe (no allergies) + Amoxicillin -> safe
    res_dad = client.post(
        "/api/clinical/allergy-check",
        json={"member_id": "mem_dad", "medicine_name": "Amoxicillin"},
    )
    assert res_dad.status_code == 200
    assert res_dad.json()["safe"] is True
    assert res_dad.json()["warnings"] == []

    # 7. Missing member -> 404; empty medicine -> 422
    assert (
        client.post(
            "/api/clinical/allergy-check",
            json={"member_id": "mem_missing", "medicine_name": "Amoxicillin"},
        ).status_code
        == 404
    )
    assert (
        client.post(
            "/api/clinical/allergy-check",
            json={"member_id": "mem_me", "medicine_name": "   "},
        ).status_code
        == 422
    )


def test_prescription_refill_persistence_and_validation(client: TestClient) -> None:
    # Seeded rx_amlodipine starts at 4 supply_days
    before = client.get("/api/prescriptions/rx_amlodipine").json()
    assert before["supply_days"] == 4
    assert before["refill_threshold"] == 7

    # Default refill (+30 days) with no body
    r1 = client.post("/api/prescriptions/rx_amlodipine/refill")
    assert r1.status_code == 200
    assert r1.json()["supply_days"] == 34

    # Explicit add_days refill (+60 days)
    r2 = client.post("/api/prescriptions/rx_amlodipine/refill", json={"add_days": 60})
    assert r2.status_code == 200
    assert r2.json()["supply_days"] == 94

    # Verify persisted in GET and /api/bootstrap
    after = client.get("/api/prescriptions/rx_amlodipine").json()
    assert after["supply_days"] == 94
    boot_rx = next(r for r in client.get("/api/bootstrap").json()["prescriptions"] if r["id"] == "rx_amlodipine")
    assert boot_rx["supply_days"] == 94

    # Create and update prescription with explicit supply_days and refill_threshold
    created = client.post(
        "/api/prescriptions",
        json={
            "member_id": "mem_me",
            "name": "Zinc",
            "dosage": "25 mg",
            "slots": ["morning"],
            "supply_days": 10,
            "refill_threshold": 5,
        },
    )
    assert created.status_code == 201
    assert created.json()["supply_days"] == 10
    assert created.json()["refill_threshold"] == 5

    updated = client.put(
        f"/api/prescriptions/{created.json()['id']}",
        json={"supply_days": 15, "refill_threshold": 3},
    )
    assert updated.status_code == 200
    assert updated.json()["supply_days"] == 15
    assert updated.json()["refill_threshold"] == 3

    # Validation & 404
    assert client.post("/api/prescriptions/rx_missing/refill", json={"add_days": 30}).status_code == 404
    assert client.post("/api/prescriptions/rx_amlodipine/refill", json={"add_days": 0}).status_code == 422
    assert client.post("/api/prescriptions/rx_amlodipine/refill", json={"add_days": 181}).status_code == 422


def test_enhanced_doctor_card_adherence_low_supply_and_allergy_warnings(
    client: TestClient, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    import sqlite3

    # 1. Sarah Doe's doctor card immediately flags rx_amlodipine in low_supply_meds
    mom_card = client.get("/api/members/mem_mom/doctor-card")
    assert mom_card.status_code == 200
    mom_body = mom_card.json()
    assert mom_body["blood_group"] == "B+"
    assert mom_body["allergy_warnings"] == []
    assert [m["id"] for m in mom_body["low_supply_meds"]] == ["rx_amlodipine"]
    assert mom_body["low_supply_meds"][0]["supply_days"] == 4

    # Refilling clears rx_amlodipine from low_supply_meds
    assert client.post("/api/prescriptions/rx_amlodipine/refill", json={"add_days": 30}).status_code == 200
    mom_card_after = client.get("/api/members/mem_mom/doctor-card").json()
    assert mom_card_after["low_supply_meds"] == []

    # 2. 7-day adherence breakdown reflects logged doses accurately
    today = dt.date.today()
    yesterday = today - dt.timedelta(days=1)
    # Sarah Doe has 3 active slots/day: rx_amlodipine (morning) + rx_metformin (morning, night)
    client.post(
        "/api/doses/toggle",
        json={"date": today.isoformat(), "prescription_id": "rx_amlodipine", "slot": "morning", "taken": True},
    )
    client.post(
        "/api/doses/toggle",
        json={"date": today.isoformat(), "prescription_id": "rx_metformin", "slot": "morning", "taken": True},
    )
    client.post(
        "/api/doses/toggle",
        json={"date": yesterday.isoformat(), "prescription_id": "rx_amlodipine", "slot": "morning", "taken": True},
    )
    client.post(
        "/api/doses/toggle",
        json={"date": yesterday.isoformat(), "prescription_id": "rx_metformin", "slot": "morning", "taken": True},
    )
    client.post(
        "/api/doses/toggle",
        json={"date": yesterday.isoformat(), "prescription_id": "rx_metformin", "slot": "night", "taken": True},
    )

    adherence_card = client.get("/api/members/mem_mom/doctor-card").json()
    adherence = adherence_card["adherence_7d"]
    assert len(adherence) == 7
    assert adherence[-1]["date"] == today.isoformat()
    assert adherence[-1]["expected"] == 3
    assert adherence[-1]["taken"] == 2
    assert adherence[-1]["adherence_pct"] == 66.7
    assert adherence[-2]["date"] == yesterday.isoformat()
    assert adherence[-2]["expected"] == 3
    assert adherence[-2]["taken"] == 3
    assert adherence[-2]["adherence_pct"] == 100.0

    # 3. Active prescription conflicting with allergy appears in doctor-card allergy_warnings
    conflict_rx = client.post(
        "/api/prescriptions",
        json={
            "member_id": "mem_me",
            "name": "Augmentin 625mg",
            "dosage": "625 mg",
            "slots": ["morning", "night"],
            "supply_days": 5,
            "refill_threshold": 7,
            "active": True,
        },
    ).json()
    # Inactive conflicting prescription should NOT be flagged on doctor card
    client.post(
        "/api/prescriptions",
        json={
            "member_id": "mem_me",
            "name": "Ampicillin",
            "dosage": "250 mg",
            "slots": ["morning"],
            "active": False,
        },
    )

    me_card = client.get("/api/members/mem_me/doctor-card").json()
    assert len(me_card["allergy_warnings"]) == 1
    assert me_card["allergy_warnings"][0]["prescription_id"] == conflict_rx["id"]
    assert me_card["allergy_warnings"][0]["allergy"] == "Penicillin"
    assert me_card["allergy_warnings"][0]["match_type"] == "cross_reactivity"
    assert [m["id"] for m in me_card["low_supply_meds"]] == [conflict_rx["id"]]

    # 4. Verify idempotent SQLite migration adds supply_days & refill_threshold to legacy prescriptions table
    legacy_rx_db = tmp_path / "legacy_rx.db"
    conn = sqlite3.connect(str(legacy_rx_db))
    conn.executescript(
        """
        CREATE TABLE _meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
        INSERT INTO _meta VALUES ('seeded', '1');
        CREATE TABLE members (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            relation TEXT NOT NULL DEFAULT '',
            blood_group TEXT NOT NULL DEFAULT '',
            allergies_json TEXT NOT NULL DEFAULT '[]',
            notes TEXT NOT NULL DEFAULT '',
            color_idx INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
        );
        INSERT INTO members VALUES ('mem_old', 'John Doe', 'Self', 'O+', '["Penicillin"]', '', 0, '2026-01-01T00:00:00Z');
        CREATE TABLE prescriptions (
            id TEXT PRIMARY KEY,
            member_id TEXT NOT NULL,
            name TEXT NOT NULL,
            dosage TEXT NOT NULL DEFAULT '',
            slots_json TEXT NOT NULL DEFAULT '[]',
            meal_rule TEXT NOT NULL DEFAULT '',
            doctor TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL
        );
        INSERT INTO prescriptions VALUES (
            'rx_old', 'mem_old', 'Vitamin D3', '1000 IU', '["morning"]', '', '', '', 1, '2026-01-01T00:00:00Z'
        );
        """
    )
    conn.commit()
    conn.close()

    monkeypatch.setenv("HEALTH_APP_DB_PATH", str(legacy_rx_db))
    with TestClient(create_app()) as migrated:
        rx = migrated.get("/api/prescriptions/rx_old").json()
        assert rx["supply_days"] == 30
        assert rx["refill_threshold"] == 7
        refilled = migrated.post("/api/prescriptions/rx_old/refill", json={"add_days": 15}).json()
        assert refilled["supply_days"] == 45




