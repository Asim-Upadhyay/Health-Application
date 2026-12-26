# Health App — FastAPI Backend

Production-grade Python **FastAPI** backend for **Health App** with persistent SQLite storage (WAL mode, enforced foreign keys, indexed tables), atomic Drafts lifecycle, secure multipart file attachments, and comprehensive Functional & Non-Functional QA test suites.

## Features

- **SQLite Persistence (`app/database.py`)**: WAL journal mode, `foreign_keys=ON`, `busy_timeout=5000`, atomic `BEGIN IMMEDIATE` write transactions, indexed tables, and one-time starter family data seeding (`Asim Upadhyay`, `Sami`, `Durga Parajuli`, `Tikaram Upadhyay`, prescriptions, summaries, vitals, alerts, and 1 draft).
- **Strict Validation (`app/models.py`)**: Pydantic v2 validation for `YYYY-MM-DD` calendar dates, blood groups, schedule slots (`morning | afternoon | evening | night`), draft kinds (`prescription | summary`), vitals tones/history, country-code E.164 phone normalization, and identifier sanitization.
- **Health Vitals & Trends**: Persistent `vitals` table tracking Blood Pressure, Fasting Sugar, Heart Rate, SpO₂, and custom vitals with automatic numeric trend history appending.
- **Drafts Lifecycle**: Save incomplete prescription/summary drafts, attach files directly to drafts, update/list/discard drafts, and atomically publish drafts into active prescriptions or summaries while transferring attached files.
- **File Security**: UUID storage filenames inside `data/uploads/`, path traversal blocking, strict 15 MB streaming upload cap (`HTTP 413`), and MIME allowlist enforcement (`HTTP 415`).
- **Backup & Restore**: Full JSON export/import (`/api/backup/export`, `/api/backup/import`) including vitals and base64-encoded file attachments.
- **Security Headers**: `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, and `Permissions-Policy`.

## Setup

```bash
cd /home/antigravity/health-app/backend
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
```

## Run the Server

```bash
.venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Interactive OpenAPI documentation is available at `http://localhost:8000/docs`.

### Environment Variables

| Variable | Default | Description |
|---|---|---|
| `HEALTH_APP_DB_PATH` | `data/health_app.db` | Override SQLite database file path (ideal for test isolation) |
| `HEALTH_APP_UPLOADS_DIR` | `data/uploads/` (or sibling `uploads/` of custom DB) | Override binary file attachment storage directory |
| `HEALTH_APP_SKIP_SEED` | `0` | Set to `1` to skip initial starter data seeding |
| `HEALTH_APP_CORS_ORIGINS` | `*` | Comma-separated allowed CORS origins |

## API Endpoints

- `GET /api/health` — Health check with DB round-trip latency (`db_ms`)
- `GET /api/bootstrap` — Full initial state (`members`, `prescriptions`, `summaries`, `drafts`, `dose_logs`, `vitals`)
- `POST /api/auth/login` (with optional `country_code` + E.164 normalization), `GET /api/auth/me`, `PATCH /api/auth/preferences`, `POST /api/auth/logout`
- `GET/POST /api/members`, `GET/PUT/DELETE /api/members/{id}`, `GET /api/members/{id}/doctor-card`
- `GET/POST /api/prescriptions`, `GET/PUT/DELETE /api/prescriptions/{id}`, `PATCH /api/prescriptions/{id}/status`
- `POST /api/doses/toggle`, `GET /api/doses/{date}`
- `GET/POST /api/summaries`, `GET/PUT/DELETE /api/summaries/{id}`
- `GET/POST /api/vitals`, `DELETE /api/vitals/{id}`
- `POST /api/files`, `GET/DELETE /api/files/{id}`
- `GET/POST /api/drafts`, `GET/PUT/DELETE /api/drafts/{id}`, `POST /api/drafts/{id}/publish`
- `GET /api/backup/export`, `POST /api/backup/import`

## Run QA Test Suites

```bash
.venv/bin/pytest -v -s
```
