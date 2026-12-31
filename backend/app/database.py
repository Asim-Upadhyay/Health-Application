"""SQLite persistence layer (WAL mode, foreign keys, atomic transactions, seeding)."""

from __future__ import annotations

import datetime as dt
import json
import os
import sqlite3
import threading
import uuid
from contextlib import contextmanager
from pathlib import Path
from typing import Iterator, Optional

BACKEND_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DATA_DIR = BACKEND_ROOT / "data"
DEFAULT_DB_PATH = DEFAULT_DATA_DIR / "health_app.db"
DEFAULT_UPLOADS_DIR = DEFAULT_DATA_DIR / "uploads"

_LOCK_REGISTRY_GUARD = threading.Lock()
_DB_WRITE_LOCKS: dict[str, threading.RLock] = {}


def utc_now_iso() -> str:
    """Return current UTC timestamp in ISO-8601 format with Z suffix."""
    return dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def new_id(prefix: str) -> str:
    """Generate a collision-resistant, URL-safe identifier."""
    return f"{prefix}_{uuid.uuid4().hex[:12]}"


def get_db_path() -> Path:
    """Resolve the active SQLite database path dynamically from environment."""
    env_path = os.environ.get("HEALTH_APP_DB_PATH", "").strip()
    if env_path:
        return Path(env_path).expanduser().resolve()
    return DEFAULT_DB_PATH.resolve()


def get_uploads_dir() -> Path:
    """Resolve the active uploads directory, co-located with DB when overridden."""
    env_uploads = os.environ.get("HEALTH_APP_UPLOADS_DIR", "").strip()
    if env_uploads:
        return Path(env_uploads).expanduser().resolve()
    env_db = os.environ.get("HEALTH_APP_DB_PATH", "").strip()
    if env_db:
        return (Path(env_db).expanduser().resolve().parent / "uploads").resolve()
    return DEFAULT_UPLOADS_DIR.resolve()


def _get_write_lock(db_path: Path) -> threading.RLock:
    key = str(db_path.resolve())
    with _LOCK_REGISTRY_GUARD:
        lock = _DB_WRITE_LOCKS.get(key)
        if lock is None:
            lock = threading.RLock()
            _DB_WRITE_LOCKS[key] = lock
        return lock


def _open_connection(
    db_path: Path, autocommit: bool = False, ensure_wal: bool = False
) -> sqlite3.Connection:
    conn = sqlite3.connect(
        str(db_path),
        timeout=15.0,
        isolation_level=None if autocommit else "",
        check_same_thread=False,
    )
    conn.row_factory = sqlite3.Row
    if ensure_wal:
        conn.execute("PRAGMA journal_mode=WAL;")
    conn.execute("PRAGMA foreign_keys=ON;")
    conn.execute("PRAGMA busy_timeout=5000;")
    conn.execute("PRAGMA synchronous=NORMAL;")
    return conn


@contextmanager
def read_connection(db_path: Optional[Path] = None) -> Iterator[sqlite3.Connection]:
    """Open a WAL-mode read connection without blocking concurrent readers."""
    target = db_path or get_db_path()
    conn = _open_connection(target, autocommit=True, ensure_wal=False)
    try:
        yield conn
    finally:
        conn.close()


@contextmanager
def write_transaction(
    db_path: Optional[Path] = None, ensure_wal: bool = False
) -> Iterator[sqlite3.Connection]:
    """Execute an atomic BEGIN IMMEDIATE write transaction safely across threads."""
    target = db_path or get_db_path()
    lock = _get_write_lock(target)
    with lock:
        conn = _open_connection(target, autocommit=True, ensure_wal=ensure_wal)
        try:
            conn.execute("BEGIN IMMEDIATE;")
            yield conn
            conn.execute("COMMIT;")
        except Exception:
            if conn.in_transaction:
                conn.execute("ROLLBACK;")
            raise
        finally:
            conn.close()


SCHEMA_SQL = """
CREATE TABLE IF NOT EXISTS _meta (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS members (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    relation TEXT NOT NULL DEFAULT '',
    blood_group TEXT NOT NULL DEFAULT '',
    allergies_json TEXT NOT NULL DEFAULT '[]',
    notes TEXT NOT NULL DEFAULT '',
    color_idx INTEGER NOT NULL DEFAULT 0,
    phone TEXT NOT NULL DEFAULT '',
    emergency_contact_name TEXT NOT NULL DEFAULT '',
    emergency_contact_phone TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS prescriptions (
    id TEXT PRIMARY KEY,
    member_id TEXT NOT NULL,
    name TEXT NOT NULL,
    dosage TEXT NOT NULL DEFAULT '',
    slots_json TEXT NOT NULL DEFAULT '[]',
    meal_rule TEXT NOT NULL DEFAULT '',
    doctor TEXT NOT NULL DEFAULT '',
    notes TEXT NOT NULL DEFAULT '',
    active INTEGER NOT NULL DEFAULT 1,
    supply_days INTEGER DEFAULT 30,
    refill_threshold INTEGER DEFAULT 7,
    created_at TEXT NOT NULL,
    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS dose_logs (
    date TEXT NOT NULL,
    prescription_id TEXT NOT NULL,
    slot TEXT NOT NULL,
    taken_at TEXT NOT NULL,
    PRIMARY KEY (date, prescription_id, slot),
    FOREIGN KEY (prescription_id) REFERENCES prescriptions(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS summaries (
    id TEXT PRIMARY KEY,
    member_id TEXT NOT NULL,
    title TEXT NOT NULL,
    category TEXT NOT NULL DEFAULT 'General',
    date TEXT NOT NULL,
    provider TEXT NOT NULL DEFAULT '',
    notes TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL,
    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS files (
    id TEXT PRIMARY KEY,
    owner_type TEXT NOT NULL CHECK (owner_type IN ('prescription', 'summary', 'draft', 'member')),
    owner_id TEXT NOT NULL,
    name TEXT NOT NULL,
    mime_type TEXT NOT NULL,
    size_bytes INTEGER NOT NULL,
    storage_name TEXT NOT NULL UNIQUE,
    uploaded_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS drafts (
    id TEXT PRIMARY KEY,
    kind TEXT NOT NULL CHECK (kind IN ('prescription', 'summary', 'message', 'sos')),
    member_id TEXT,
    title TEXT NOT NULL DEFAULT '',
    payload_json TEXT NOT NULL DEFAULT '{}',
    updated_at TEXT NOT NULL,
    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    phone TEXT NOT NULL UNIQUE,
    auth_provider TEXT NOT NULL DEFAULT 'phone',
    lang TEXT NOT NULL DEFAULT 'en' CHECK (lang IN ('en', 'ne')),
    created_at TEXT NOT NULL,
    last_login_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS sessions (
    token TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    created_at TEXT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS vitals (
    id TEXT PRIMARY KEY,
    member_id TEXT NOT NULL,
    label TEXT NOT NULL,
    value TEXT NOT NULL,
    unit TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'Normal',
    tone TEXT NOT NULL DEFAULT 'good',
    history_json TEXT NOT NULL DEFAULT '[]',
    updated_at TEXT NOT NULL,
    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS alerts (
    id TEXT PRIMARY KEY,
    member_id TEXT,
    category TEXT NOT NULL CHECK (category IN ('sos', 'missed_dose', 'ambulance', 'blood', 'refill', 'system')),
    severity TEXT NOT NULL CHECK (severity IN ('critical', 'high', 'medium', 'info')),
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    action_type TEXT NOT NULL DEFAULT '',
    action_payload_json TEXT NOT NULL DEFAULT '{}',
    is_read INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL,
    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS ambulance_dispatches (
    id TEXT PRIMARY KEY,
    member_id TEXT,
    member_name TEXT NOT NULL DEFAULT '',
    blood_group TEXT NOT NULL DEFAULT '',
    ambulance_number TEXT NOT NULL DEFAULT '102',
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    accuracy_m REAL,
    landmark TEXT NOT NULL DEFAULT '',
    maps_url TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'dispatched' CHECK (status IN ('locating', 'dispatched', 'en_route', 'arrived', 'cancelled')),
    eta_minutes INTEGER,
    notes TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS communications (
    id TEXT PRIMARY KEY,
    member_id TEXT,
    member_name TEXT NOT NULL DEFAULT '',
    channel TEXT NOT NULL CHECK (channel IN ('sms', 'whatsapp', 'call', 'in_app', 'draft')),
    tone TEXT NOT NULL DEFAULT 'gentle' CHECK (tone IN ('gentle', 'urgent', 'sos', 'blood')),
    lang TEXT NOT NULL DEFAULT 'en' CHECK (lang IN ('en', 'ne')),
    recipient_phone TEXT NOT NULL DEFAULT '',
    subject TEXT NOT NULL DEFAULT '',
    message TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'logged' CHECK (status IN ('draft', 'sent', 'logged')),
    prescription_id TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL,
    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_prescriptions_member_id ON prescriptions(member_id);
CREATE INDEX IF NOT EXISTS idx_prescriptions_active ON prescriptions(active);
CREATE INDEX IF NOT EXISTS idx_dose_logs_date ON dose_logs(date);
CREATE INDEX IF NOT EXISTS idx_dose_logs_prescription_id ON dose_logs(prescription_id);
CREATE INDEX IF NOT EXISTS idx_summaries_member_id ON summaries(member_id);
CREATE INDEX IF NOT EXISTS idx_summaries_date ON summaries(date);
CREATE INDEX IF NOT EXISTS idx_files_owner ON files(owner_type, owner_id);
CREATE INDEX IF NOT EXISTS idx_drafts_kind ON drafts(kind);
CREATE INDEX IF NOT EXISTS idx_drafts_member_id ON drafts(member_id);
CREATE INDEX IF NOT EXISTS idx_drafts_updated_at ON drafts(updated_at);
CREATE INDEX IF NOT EXISTS idx_users_phone ON users(phone);
CREATE INDEX IF NOT EXISTS idx_sessions_user_id ON sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_vitals_member_id ON vitals(member_id);
CREATE INDEX IF NOT EXISTS idx_vitals_updated_at ON vitals(updated_at);
CREATE INDEX IF NOT EXISTS idx_alerts_member_id ON alerts(member_id);
CREATE INDEX IF NOT EXISTS idx_alerts_is_read ON alerts(is_read);
CREATE INDEX IF NOT EXISTS idx_alerts_created_at ON alerts(created_at);
CREATE INDEX IF NOT EXISTS idx_dispatches_member_id ON ambulance_dispatches(member_id);
CREATE INDEX IF NOT EXISTS idx_dispatches_status ON ambulance_dispatches(status);
CREATE INDEX IF NOT EXISTS idx_dispatches_created_at ON ambulance_dispatches(created_at);
CREATE INDEX IF NOT EXISTS idx_communications_member_id ON communications(member_id);
CREATE INDEX IF NOT EXISTS idx_communications_created_at ON communications(created_at);
"""


def _run_migrations(conn: sqlite3.Connection) -> None:
    """Apply safe, idempotent schema migrations for existing SQLite databases."""
    member_cols = {
        row["name"] for row in conn.execute("PRAGMA table_info(members)").fetchall()
    }
    member_column_migrations = (
        ("phone", "ALTER TABLE members ADD COLUMN phone TEXT NOT NULL DEFAULT ''"),
        (
            "emergency_contact_name",
            "ALTER TABLE members ADD COLUMN emergency_contact_name TEXT NOT NULL DEFAULT ''",
        ),
        (
            "emergency_contact_phone",
            "ALTER TABLE members ADD COLUMN emergency_contact_phone TEXT NOT NULL DEFAULT ''",
        ),
    )
    for col_name, alter_sql in member_column_migrations:
        if col_name not in member_cols:
            conn.execute(alter_sql)

    rx_cols = {
        row["name"] for row in conn.execute("PRAGMA table_info(prescriptions)").fetchall()
    }
    rx_column_migrations = (
        ("supply_days", "ALTER TABLE prescriptions ADD COLUMN supply_days INTEGER DEFAULT 30"),
        (
            "refill_threshold",
            "ALTER TABLE prescriptions ADD COLUMN refill_threshold INTEGER DEFAULT 7",
        ),
    )
    for col_name, alter_sql in rx_column_migrations:
        if col_name not in rx_cols:
            conn.execute(alter_sql)

    # Upgrade drafts CHECK constraint to allow 'message' and 'sos' if created by older schema
    drafts_meta = conn.execute(
        "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'drafts'"
    ).fetchone()
    if drafts_meta and drafts_meta["sql"] and "'message'" not in drafts_meta["sql"]:
        conn.execute(
            """
            CREATE TABLE drafts_migrated (
                id TEXT PRIMARY KEY,
                kind TEXT NOT NULL CHECK (kind IN ('prescription', 'summary', 'message', 'sos')),
                member_id TEXT,
                title TEXT NOT NULL DEFAULT '',
                payload_json TEXT NOT NULL DEFAULT '{}',
                updated_at TEXT NOT NULL,
                FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
            )
            """
        )
        conn.execute(
            """
            INSERT INTO drafts_migrated (id, kind, member_id, title, payload_json, updated_at)
            SELECT id, kind, member_id, title, payload_json, updated_at FROM drafts
            """
        )
        conn.execute("DROP TABLE drafts")
        conn.execute("ALTER TABLE drafts_migrated RENAME TO drafts")
        conn.execute("CREATE INDEX IF NOT EXISTS idx_drafts_kind ON drafts(kind)")
        conn.execute("CREATE INDEX IF NOT EXISTS idx_drafts_member_id ON drafts(member_id)")
        conn.execute("CREATE INDEX IF NOT EXISTS idx_drafts_updated_at ON drafts(updated_at)")


def _seed_initial_alerts(conn: sqlite3.Connection, now: str) -> None:
    """Seed 2 initial realistic caregiver & emergency readiness alerts if alerts table is empty."""
    alert_count = conn.execute("SELECT COUNT(*) FROM alerts").fetchone()[0]
    if alert_count > 0:
        return

    alerts = [
        (
            "alt_overdue_dad_metformin",
            "mem_dad",
            "missed_dose",
            "high",
            "Caregiver Watch: Tikaram Upadhyay — Metformin 500mg",
            "Morning dose of Metformin 500 mg for Tikaram Upadhyay has not been logged yet. Send a gentle check-in reminder or log the dose.",
            "draft_reminder",
            json.dumps(
                {
                    "member_id": "mem_dad",
                    "prescription_id": "rx_dad_metformin",
                    "slot": "morning",
                    "med_name": "Metformin",
                    "dosage": "500 mg",
                }
            ),
            0,
            now,
        ),
        (
            "alt_system_gps_ready",
            "mem_me",
            "system",
            "info",
            "Health App Nepal Emergency & GPS Sync Ready",
            "National Ambulance (102), HAMS Hospital (+977-1-4377404), Nepal Red Cross Blood Bank (+977-1-4288485), and one-tap GPS sync are active for your family.",
            "open_emergency",
            json.dumps({"ambulance_number": "102", "blood_bank": "+977-1-4288485"}),
            0,
            now,
        ),
    ]
    conn.executemany(
        """
        INSERT INTO alerts (
            id, member_id, category, severity, title, message,
            action_type, action_payload_json, is_read, created_at
        )
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        alerts,
    )


def _seed_starter_data(conn: sqlite3.Connection) -> None:
    """Seed starter family data into a brand-new empty database."""
    base_dt = dt.datetime.now(dt.timezone.utc).replace(microsecond=0)
    now = base_dt.isoformat()
    t0 = (base_dt - dt.timedelta(seconds=4)).isoformat()
    t1 = (base_dt - dt.timedelta(seconds=3)).isoformat()
    t2 = (base_dt - dt.timedelta(seconds=2)).isoformat()
    t3 = (base_dt - dt.timedelta(seconds=1)).isoformat()
    t4 = now
    today = dt.date.today().isoformat()
    last_month = (dt.date.today() - dt.timedelta(days=28)).isoformat()
    two_months_ago = (dt.date.today() - dt.timedelta(days=62)).isoformat()

    members = [
        (
            "mem_priyanka",
            "Priyanka",
            "Family",
            "",
            json.dumps([]),
            "",
            4,
            "",
            "Asim Upadhyay",
            "+977-9801000001",
            t0,
        ),
        (
            "mem_me",
            "Asim Upadhyay",
            "Self",
            "B+",
            json.dumps(["Penicillin"]),
            "Annual physical due next autumn. Prefer morning appointments.",
            0,
            "+977-9801000001",
            "Rehan Bist",
            "+977-9801000002",
            t1,
        ),
        (
            "mem_sami",
            "Rehan Bist",
            "Family",
            "A+",
            json.dumps([]),
            "Routine wellness & preventive checkups.",
            1,
            "+977-9801000002",
            "Asim Upadhyay",
            "+977-9801000001",
            t2,
        ),
        (
            "mem_mom",
            "Durga Parajuli",
            "Mother",
            "B+",
            json.dumps(["Sulfa drugs"]),
            "Monitors blood pressure weekly. Primary hospital: HAMS Hospital, Dhumbarahi.",
            2,
            "+977-9801000003",
            "Asim Upadhyay",
            "+977-9801000001",
            t3,
        ),
        (
            "mem_dad",
            "Tikaram Upadhyay",
            "Father",
            "B+",
            json.dumps([]),
            "Routine lipid & HbA1c panel every 6 months. Walks 30 mins daily.",
            3,
            "+977-9801000004",
            "Asim Upadhyay",
            "+977-9801000001",
            t4,
        ),
    ]
    conn.executemany(
        """
        INSERT INTO members (
            id, name, relation, blood_group, allergies_json, notes, color_idx,
            phone, emergency_contact_name, emergency_contact_phone, created_at
        )
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        members,
    )

    prescriptions = [
        (
            "rx_priyanka_b12_vitc_iron",
            "mem_priyanka",
            "Vitamin B12 + Vitamin C + Iron",
            "1 tablet",
            json.dumps(["morning"]),
            "After breakfast",
            "",
            "Daily Vitamin B12, Vitamin C & Iron tablets.",
            1,
            30,
            7,
            t0,
        ),
        (
            "rx_vitd3",
            "mem_me",
            "Vitamin D3",
            "2000 IU",
            json.dumps(["morning"]),
            "After breakfast",
            "Dr. Priya Sharma",
            "Take with a meal containing healthy fats for absorption.",
            1,
            28,
            7,
            now,
        ),
        (
            "rx_amlodipine",
            "mem_mom",
            "Amlodipine",
            "5 mg",
            json.dumps(["morning"]),
            "Before or after meal",
            "Dr. Rajesh Mehta",
            "Monitor morning systolic BP twice a week.",
            1,
            4,
            7,
            now,
        ),
        (
            "rx_metformin",
            "mem_mom",
            "Metformin ER",
            "500 mg",
            json.dumps(["morning", "night"]),
            "After meal",
            "Dr. Elena Vance",
            "Extended release tablet; swallow whole.",
            1,
            24,
            7,
            now,
        ),
        (
            "rx_dad_metformin",
            "mem_dad",
            "Metformin",
            "500 mg",
            json.dumps(["morning"]),
            "After breakfast",
            "Dr. Marcus Chen",
            "Take with morning meal to support glycemic control.",
            1,
            26,
            7,
            now,
        ),
        (
            "rx_atorvastatin",
            "mem_dad",
            "Atorvastatin",
            "20 mg",
            json.dumps(["night"]),
            "After dinner",
            "Dr. Marcus Chen",
            "Avoid grapefruit juice.",
            1,
            30,
            7,
            now,
        ),
    ]
    conn.executemany(
        """
        INSERT INTO prescriptions (
            id, member_id, name, dosage, slots_json, meal_rule, doctor, notes,
            active, supply_days, refill_threshold, created_at
        )
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        prescriptions,
    )

    summaries = [
        (
            "sum_me_checkup",
            "mem_me",
            "Annual Wellness & Blood Panel",
            "Lab Report",
            last_month,
            "Metro Diagnostics",
            "CBC, metabolic panel, and thyroid within normal limits. Vitamin D mildly low at 26 ng/mL; started 2000 IU daily.",
            now,
        ),
        (
            "sum_mom_cardio",
            "mem_mom",
            "Cardiology Follow-Up",
            "Consultation",
            two_months_ago,
            "City Heart Care - Dr. Rajesh Mehta",
            "BP well controlled at 124/78 mmHg. ECG normal sinus rhythm. Continue Amlodipine 5 mg daily.",
            now,
        ),
        (
            "sum_dad_lipid",
            "mem_dad",
            "Semi-Annual Lipid & HbA1c Panel",
            "Lab Report",
            last_month,
            "Apex Pathology Lab",
            "LDL improved to 92 mg/dL, HDL 51 mg/dL, HbA1c 5.6%. Continue Atorvastatin 20 mg at night.",
            now,
        ),
    ]
    conn.executemany(
        """
        INSERT INTO summaries (id, member_id, title, category, date, provider, notes, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """,
        summaries,
    )

    sample_draft_payload = {
        "member_id": "mem_dad",
        "title": "Dental Cleaning & X-Ray Notes",
        "category": "Dental",
        "date": today,
        "provider": "BrightSmile Clinic",
        "notes": "Draft notes awaiting receipt upload before publishing.",
    }
    conn.execute(
        """
        INSERT INTO drafts (id, kind, member_id, title, payload_json, updated_at)
        VALUES (?, ?, ?, ?, ?, ?)
        """,
        (
            "drf_starter_1",
            "summary",
            "mem_dad",
            "Dental Cleaning & X-Ray Notes",
            json.dumps(sample_draft_payload),
            now,
        ),
    )

    vitals = [
        (
            "vit_me_bp",
            "mem_me",
            "Blood Pressure",
            "118/76",
            "mmHg",
            "Optimal",
            "good",
            json.dumps([122, 120, 119, 121, 118]),
            now,
        ),
        (
            "vit_me_sugar",
            "mem_me",
            "Fasting Sugar",
            "92",
            "mg/dL",
            "Normal",
            "good",
            json.dumps([95, 94, 91, 93, 92]),
            now,
        ),
        (
            "vit_me_hr",
            "mem_me",
            "Heart Rate",
            "68",
            "bpm",
            "Resting",
            "good",
            json.dumps([71, 70, 69, 72, 68]),
            now,
        ),
        (
            "vit_me_spo2",
            "mem_me",
            "SpO₂",
            "99",
            "%",
            "Optimal",
            "good",
            json.dumps([98, 99, 98, 99, 99]),
            now,
        ),
        (
            "vit_mom_bp",
            "mem_mom",
            "Blood Pressure",
            "126/80",
            "mmHg",
            "Controlled",
            "good",
            json.dumps([134, 130, 128, 125, 126]),
            now,
        ),
        (
            "vit_mom_sugar",
            "mem_mom",
            "Fasting Sugar",
            "108",
            "mg/dL",
            "Monitor",
            "warn",
            json.dumps([116, 112, 110, 109, 108]),
            now,
        ),
        (
            "vit_dad_hr",
            "mem_dad",
            "Heart Rate",
            "72",
            "bpm",
            "Normal",
            "good",
            json.dumps([74, 73, 75, 71, 72]),
            now,
        ),
        (
            "vit_dad_spo2",
            "mem_dad",
            "SpO₂",
            "98",
            "%",
            "Optimal",
            "good",
            json.dumps([97, 98, 98, 97, 98]),
            now,
        ),
    ]
    conn.executemany(
        """
        INSERT INTO vitals (id, member_id, label, value, unit, status, tone, history_json, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        vitals,
    )

    _seed_initial_alerts(conn, now)


def init_db(db_path: Optional[Path] = None, uploads_dir: Optional[Path] = None) -> None:
    """Initialize schema, migrations, indexes, upload directory, and one-time starter seed."""
    target_db = db_path or get_db_path()
    target_uploads = uploads_dir or get_uploads_dir()
    target_db.parent.mkdir(parents=True, exist_ok=True)
    target_uploads.mkdir(parents=True, exist_ok=True)

    skip_seed = os.environ.get("HEALTH_APP_SKIP_SEED", "").strip() == "1"

    with write_transaction(target_db, ensure_wal=True) as conn:
        for statement in SCHEMA_SQL.strip().split(";"):
            stmt = statement.strip()
            if stmt:
                conn.execute(stmt + ";")

        _run_migrations(conn)

        meta_row = conn.execute("SELECT value FROM _meta WHERE key = 'seeded'").fetchone()
        if meta_row is None and not skip_seed:
            member_count = conn.execute("SELECT COUNT(*) FROM members").fetchone()[0]
            rx_count = conn.execute("SELECT COUNT(*) FROM prescriptions").fetchone()[0]
            sum_count = conn.execute("SELECT COUNT(*) FROM summaries").fetchone()[0]
            draft_count = conn.execute("SELECT COUNT(*) FROM drafts").fetchone()[0]
            vital_count = conn.execute("SELECT COUNT(*) FROM vitals").fetchone()[0]
            if (
                member_count == 0
                and rx_count == 0
                and sum_count == 0
                and draft_count == 0
                and vital_count == 0
            ):
                _seed_starter_data(conn)
            conn.execute(
                "INSERT OR REPLACE INTO _meta (key, value) VALUES ('seeded', '1')"
            )


def safe_resolve_upload_path(storage_name: str, uploads_dir: Optional[Path] = None) -> Path:
    """Resolve a storage filename strictly inside uploads_dir, blocking traversal."""
    if not storage_name or "/" in storage_name or "\\" in storage_name or ".." in storage_name:
        raise ValueError("Unsafe storage filename")
    base = (uploads_dir or get_uploads_dir()).resolve()
    candidate = (base / storage_name).resolve()
    if not candidate.is_relative_to(base):
        raise ValueError("Path traversal detected")
    return candidate


def safe_delete_storage_files(storage_names: list[str], uploads_dir: Optional[Path] = None) -> None:
    """Best-effort safe deletion of uploaded files on disk."""
    base = (uploads_dir or get_uploads_dir()).resolve()
    for name in storage_names:
        try:
            path = safe_resolve_upload_path(name, base)
            if path.is_file():
                path.unlink()
        except (ValueError, OSError):
            continue
