"""Strict Pydantic v2 models and validators for Health App API."""

from __future__ import annotations

import datetime as dt
import math
import re
from typing import Any, Literal, Optional

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

VALID_BLOOD_GROUPS = frozenset({"", "A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-", "Unknown"})
VALID_SLOTS = ("morning", "afternoon", "evening", "night")
VALID_VITAL_TONES = frozenset({"good", "ok", "normal", "warn", "warning", "alert", "danger", "info", "neutral"})
SlotLiteral = Literal["morning", "afternoon", "evening", "night"]
DraftKindLiteral = Literal["prescription", "summary", "message", "sos"]
OwnerTypeLiteral = Literal["prescription", "summary", "draft", "member"]
LangLiteral = Literal["en", "ne"]
AuthProviderLiteral = Literal["phone", "google", "apple", "guest"]
AlertCategoryLiteral = Literal["sos", "missed_dose", "ambulance", "blood", "refill", "system"]
AlertSeverityLiteral = Literal["critical", "high", "medium", "info"]
DispatchStatusLiteral = Literal["locating", "dispatched", "en_route", "arrived", "cancelled"]
CommChannelLiteral = Literal["sms", "whatsapp", "call", "in_app", "draft"]
CommToneLiteral = Literal["gentle", "urgent", "sos", "blood"]
CommStatusLiteral = Literal["draft", "sent", "logged"]
AutoDraftKindLiteral = Literal["missed_dose", "sos", "blood_request"]
AutoDraftToneLiteral = Literal["gentle", "urgent", "sos"]

_DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
_SAFE_ID_RE = re.compile(r"^[A-Za-z0-9_-]{1,64}$")
# Latin letters + Devanagari letters/marks (excluding digits/dandas) + space, hyphen, dot
_AUTH_NAME_ALLOWED_RE = re.compile(r"^[A-Za-z\u00C0-\u024F\u0900-\u0963\u0971-\u097F .\-]+$")
_AUTH_NAME_LETTER_RE = re.compile(r"[A-Za-z\u00C0-\u024F\u0904-\u0939\u0958-\u0961\u0972-\u097F]")
_PHONE_CHARS_RE = re.compile(r"^\+?[\d\s\-()]+$")
_COUNTRY_CODE_RE = re.compile(r"^\+?[1-9]\d{0,2}$")


def validate_iso_date(value: str) -> str:
    """Validate strict YYYY-MM-DD calendar date."""
    if not isinstance(value, str):
        raise ValueError("Date must be a string in YYYY-MM-DD format")
    cleaned = value.strip()
    if not _DATE_RE.match(cleaned):
        raise ValueError("Date must match YYYY-MM-DD format")
    try:
        dt.date.fromisoformat(cleaned)
    except ValueError as exc:
        raise ValueError(f"Invalid calendar date: {cleaned}") from exc
    return cleaned


def validate_safe_id(value: str) -> str:
    """Ensure identifier is safe (no path traversal or control chars)."""
    if not isinstance(value, str) or not _SAFE_ID_RE.match(value):
        raise ValueError("Invalid identifier format")
    return value


def _strip_required(value: str, field_name: str, max_len: int) -> str:
    cleaned = value.strip()
    if not cleaned:
        raise ValueError(f"{field_name} must not be empty")
    if len(cleaned) > max_len:
        raise ValueError(f"{field_name} exceeds maximum length of {max_len}")
    return cleaned


def _dedupe_slots(slots: list[SlotLiteral]) -> list[SlotLiteral]:
    seen: set[str] = set()
    ordered: list[SlotLiteral] = []
    for s in slots:
        if s not in seen:
            seen.add(s)
            ordered.append(s)
    return ordered


# ---------------------------------------------------------------------------
# File Models
# ---------------------------------------------------------------------------


class FileOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    owner_type: OwnerTypeLiteral
    owner_id: str
    name: str
    mime_type: str
    size_bytes: int
    uploaded_at: str
    url: str


# ---------------------------------------------------------------------------
# Member Models
# ---------------------------------------------------------------------------


class MemberBase(BaseModel):
    name: str = Field(..., min_length=1, max_length=120)
    relation: str = Field(default="", max_length=60)
    blood_group: str = Field(default="", max_length=16)
    allergies: list[str] = Field(default_factory=list, max_length=50)
    notes: str = Field(default="", max_length=2000)
    color_idx: int = Field(default=0, ge=0, le=20)
    phone: str = Field(default="", max_length=32)
    emergency_contact_name: str = Field(default="", max_length=120)
    emergency_contact_phone: str = Field(default="", max_length=32)

    @field_validator("name")
    @classmethod
    def check_name(cls, v: str) -> str:
        return _strip_required(v, "name", 120)

    @field_validator("relation", "notes", "phone", "emergency_contact_name", "emergency_contact_phone")
    @classmethod
    def strip_text(cls, v: str) -> str:
        return v.strip()

    @field_validator("blood_group")
    @classmethod
    def check_blood_group(cls, v: str) -> str:
        cleaned = v.strip()
        if cleaned not in VALID_BLOOD_GROUPS:
            allowed = ", ".join(sorted(g for g in VALID_BLOOD_GROUPS if g))
            raise ValueError(f"Invalid blood_group '{cleaned}'. Allowed: {allowed}")
        return cleaned

    @field_validator("allergies")
    @classmethod
    def check_allergies(cls, v: list[str]) -> list[str]:
        cleaned: list[str] = []
        seen: set[str] = set()
        for item in v:
            s = item.strip()
            if not s:
                continue
            if len(s) > 100:
                raise ValueError("Each allergy entry must be at most 100 characters")
            key = s.lower()
            if key not in seen:
                seen.add(key)
                cleaned.append(s)
        return cleaned


class MemberCreate(MemberBase):
    pass


class MemberUpdate(BaseModel):
    name: Optional[str] = Field(default=None, min_length=1, max_length=120)
    relation: Optional[str] = Field(default=None, max_length=60)
    blood_group: Optional[str] = Field(default=None, max_length=16)
    allergies: Optional[list[str]] = Field(default=None, max_length=50)
    notes: Optional[str] = Field(default=None, max_length=2000)
    color_idx: Optional[int] = Field(default=None, ge=0, le=20)
    phone: Optional[str] = Field(default=None, max_length=32)
    emergency_contact_name: Optional[str] = Field(default=None, max_length=120)
    emergency_contact_phone: Optional[str] = Field(default=None, max_length=32)

    @field_validator("name")
    @classmethod
    def check_name(cls, v: Optional[str]) -> Optional[str]:
        if v is None:
            return None
        return _strip_required(v, "name", 120)

    @field_validator("relation", "notes", "phone", "emergency_contact_name", "emergency_contact_phone")
    @classmethod
    def strip_text(cls, v: Optional[str]) -> Optional[str]:
        return v.strip() if v is not None else None

    @field_validator("blood_group")
    @classmethod
    def check_blood_group(cls, v: Optional[str]) -> Optional[str]:
        if v is None:
            return None
        cleaned = v.strip()
        if cleaned not in VALID_BLOOD_GROUPS:
            allowed = ", ".join(sorted(g for g in VALID_BLOOD_GROUPS if g))
            raise ValueError(f"Invalid blood_group '{cleaned}'. Allowed: {allowed}")
        return cleaned

    @field_validator("allergies")
    @classmethod
    def check_allergies(cls, v: Optional[list[str]]) -> Optional[list[str]]:
        if v is None:
            return None
        cleaned: list[str] = []
        seen: set[str] = set()
        for item in v:
            s = item.strip()
            if not s:
                continue
            if len(s) > 100:
                raise ValueError("Each allergy entry must be at most 100 characters")
            key = s.lower()
            if key not in seen:
                seen.add(key)
                cleaned.append(s)
        return cleaned


class MemberOut(MemberBase):
    id: str
    created_at: str


# ---------------------------------------------------------------------------
# Prescription Models
# ---------------------------------------------------------------------------


class PrescriptionCreate(BaseModel):
    member_id: str = Field(..., min_length=1, max_length=64)
    name: str = Field(..., min_length=1, max_length=200)
    dosage: str = Field(default="", max_length=120)
    slots: list[SlotLiteral] = Field(..., min_length=1, max_length=4)
    meal_rule: str = Field(default="", max_length=120)
    doctor: str = Field(default="", max_length=120)
    notes: str = Field(default="", max_length=2000)
    active: bool = True
    supply_days: int = Field(default=30, ge=0, le=365)
    refill_threshold: int = Field(default=7, ge=1, le=90)

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: str) -> str:
        return validate_safe_id(v.strip())

    @field_validator("name")
    @classmethod
    def check_name(cls, v: str) -> str:
        return _strip_required(v, "name", 200)

    @field_validator("dosage", "meal_rule", "doctor", "notes")
    @classmethod
    def strip_text(cls, v: str) -> str:
        return v.strip()

    @field_validator("slots")
    @classmethod
    def dedupe(cls, v: list[SlotLiteral]) -> list[SlotLiteral]:
        deduped = _dedupe_slots(v)
        if not deduped:
            raise ValueError("At least one schedule slot is required")
        return deduped


class PrescriptionUpdate(BaseModel):
    member_id: Optional[str] = Field(default=None, min_length=1, max_length=64)
    name: Optional[str] = Field(default=None, min_length=1, max_length=200)
    dosage: Optional[str] = Field(default=None, max_length=120)
    slots: Optional[list[SlotLiteral]] = Field(default=None, min_length=1, max_length=4)
    meal_rule: Optional[str] = Field(default=None, max_length=120)
    doctor: Optional[str] = Field(default=None, max_length=120)
    notes: Optional[str] = Field(default=None, max_length=2000)
    active: Optional[bool] = None
    supply_days: Optional[int] = Field(default=None, ge=0, le=365)
    refill_threshold: Optional[int] = Field(default=None, ge=1, le=90)

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: Optional[str]) -> Optional[str]:
        return validate_safe_id(v.strip()) if v is not None else None

    @field_validator("name")
    @classmethod
    def check_name(cls, v: Optional[str]) -> Optional[str]:
        return _strip_required(v, "name", 200) if v is not None else None

    @field_validator("dosage", "meal_rule", "doctor", "notes")
    @classmethod
    def strip_text(cls, v: Optional[str]) -> Optional[str]:
        return v.strip() if v is not None else None

    @field_validator("slots")
    @classmethod
    def dedupe(cls, v: Optional[list[SlotLiteral]]) -> Optional[list[SlotLiteral]]:
        if v is None:
            return None
        deduped = _dedupe_slots(v)
        if not deduped:
            raise ValueError("At least one schedule slot is required")
        return deduped


class PrescriptionStatusUpdate(BaseModel):
    active: bool


class RefillRequest(BaseModel):
    add_days: int = Field(default=30, ge=1, le=180)


class PrescriptionOut(BaseModel):
    id: str
    member_id: str
    name: str
    dosage: str
    slots: list[SlotLiteral]
    meal_rule: str
    doctor: str
    notes: str
    active: bool
    supply_days: int = Field(default=30, ge=0, le=365)
    refill_threshold: int = Field(default=7, ge=1, le=90)
    created_at: str
    files: list[FileOut] = Field(default_factory=list)


class AllergyCheckRequest(BaseModel):
    member_id: str = Field(..., min_length=1, max_length=64)
    medicine_name: str = Field(..., min_length=1, max_length=200)

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: str) -> str:
        return validate_safe_id(v.strip())

    @field_validator("medicine_name")
    @classmethod
    def check_medicine_name(cls, v: str) -> str:
        return _strip_required(v, "medicine_name", 200)


class AllergyWarningOut(BaseModel):
    allergy: str
    medicine: str
    match_type: Literal["direct", "cross_reactivity"]
    drug_class: str = ""
    severity: Literal["high", "critical"] = "high"
    message: str


class AllergyCheckResponse(BaseModel):
    member_id: str
    medicine_name: str
    safe: bool
    warnings: list[AllergyWarningOut] = Field(default_factory=list)


# ---------------------------------------------------------------------------
# Dose Log Models
# ---------------------------------------------------------------------------


class DoseToggleRequest(BaseModel):
    date: str
    prescription_id: str = Field(..., min_length=1, max_length=64)
    slot: SlotLiteral
    taken: Optional[bool] = None

    @field_validator("date")
    @classmethod
    def check_date(cls, v: str) -> str:
        return validate_iso_date(v)

    @field_validator("prescription_id")
    @classmethod
    def check_prescription_id(cls, v: str) -> str:
        return validate_safe_id(v.strip())


class DoseLogOut(BaseModel):
    date: str
    prescription_id: str
    slot: SlotLiteral
    taken_at: str


class DoseToggleResponse(BaseModel):
    date: str
    prescription_id: str
    slot: SlotLiteral
    taken: bool
    taken_at: Optional[str] = None


# ---------------------------------------------------------------------------
# Medical Summary Models
# ---------------------------------------------------------------------------


class SummaryCreate(BaseModel):
    member_id: str = Field(..., min_length=1, max_length=64)
    title: str = Field(..., min_length=1, max_length=200)
    category: str = Field(default="General", max_length=80)
    date: str
    provider: str = Field(default="", max_length=160)
    notes: str = Field(default="", max_length=10000)

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: str) -> str:
        return validate_safe_id(v.strip())

    @field_validator("title")
    @classmethod
    def check_title(cls, v: str) -> str:
        return _strip_required(v, "title", 200)

    @field_validator("date")
    @classmethod
    def check_date(cls, v: str) -> str:
        return validate_iso_date(v)

    @field_validator("category", "provider", "notes")
    @classmethod
    def strip_text(cls, v: str) -> str:
        return v.strip()


class SummaryUpdate(BaseModel):
    member_id: Optional[str] = Field(default=None, min_length=1, max_length=64)
    title: Optional[str] = Field(default=None, min_length=1, max_length=200)
    category: Optional[str] = Field(default=None, max_length=80)
    date: Optional[str] = None
    provider: Optional[str] = Field(default=None, max_length=160)
    notes: Optional[str] = Field(default=None, max_length=10000)

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: Optional[str]) -> Optional[str]:
        return validate_safe_id(v.strip()) if v is not None else None

    @field_validator("title")
    @classmethod
    def check_title(cls, v: Optional[str]) -> Optional[str]:
        return _strip_required(v, "title", 200) if v is not None else None

    @field_validator("date")
    @classmethod
    def check_date(cls, v: Optional[str]) -> Optional[str]:
        return validate_iso_date(v) if v is not None else None

    @field_validator("category", "provider", "notes")
    @classmethod
    def strip_text(cls, v: Optional[str]) -> Optional[str]:
        return v.strip() if v is not None else None


class SummaryOut(BaseModel):
    id: str
    member_id: str
    title: str
    category: str
    date: str
    provider: str
    notes: str
    created_at: str
    files: list[FileOut] = Field(default_factory=list)


# ---------------------------------------------------------------------------
# Draft Models
# ---------------------------------------------------------------------------


class DraftCreate(BaseModel):
    kind: DraftKindLiteral
    member_id: Optional[str] = Field(default=None, max_length=64)
    title: str = Field(default="", max_length=200)
    payload: dict[str, Any] = Field(default_factory=dict)

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: Optional[str]) -> Optional[str]:
        if v is None or v.strip() == "":
            return None
        return validate_safe_id(v.strip())

    @field_validator("title")
    @classmethod
    def strip_title(cls, v: str) -> str:
        return v.strip()


class DraftUpdate(BaseModel):
    kind: Optional[DraftKindLiteral] = None
    member_id: Optional[str] = Field(default=None, max_length=64)
    title: Optional[str] = Field(default=None, max_length=200)
    payload: Optional[dict[str, Any]] = None

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: Optional[str]) -> Optional[str]:
        if v is None:
            return None
        if v.strip() == "":
            return None
        return validate_safe_id(v.strip())

    @field_validator("title")
    @classmethod
    def strip_title(cls, v: Optional[str]) -> Optional[str]:
        return v.strip() if v is not None else None


class DraftOut(BaseModel):
    id: str
    kind: DraftKindLiteral
    member_id: Optional[str] = None
    title: str
    payload: dict[str, Any]
    updated_at: str
    files: list[FileOut] = Field(default_factory=list)


class DraftPublishResponse(BaseModel):
    published_kind: DraftKindLiteral
    record: PrescriptionOut | SummaryOut


# ---------------------------------------------------------------------------
# Health Vitals Models
# ---------------------------------------------------------------------------


def _validate_vital_history(v: Optional[list[float | int]]) -> Optional[list[float | int]]:
    if v is None:
        return None
    cleaned: list[float | int] = []
    for item in v:
        if isinstance(item, bool) or not isinstance(item, (int, float)):
            raise ValueError("Vital history entries must be numeric")
        num = float(item)
        if not math.isfinite(num):
            raise ValueError("Vital history entries must be finite numbers")
        cleaned.append(int(num) if num.is_integer() else round(num, 2))
    return cleaned


class VitalUpsertRequest(BaseModel):
    id: Optional[str] = Field(default=None, max_length=64)
    member_id: str = Field(..., min_length=1, max_length=64)
    label: str = Field(..., min_length=1, max_length=120)
    value: str = Field(..., min_length=1, max_length=64)
    unit: str = Field(default="", max_length=32)
    status: str = Field(default="Normal", max_length=60)
    tone: str = Field(default="good", max_length=24)
    history: Optional[list[float | int]] = Field(default=None, max_length=100)

    @field_validator("id")
    @classmethod
    def check_id(cls, v: Optional[str]) -> Optional[str]:
        if v is None or v.strip() == "":
            return None
        return validate_safe_id(v.strip())

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: str) -> str:
        return validate_safe_id(v.strip())

    @field_validator("label")
    @classmethod
    def check_label(cls, v: str) -> str:
        return _strip_required(v, "label", 120)

    @field_validator("value", mode="before")
    @classmethod
    def coerce_value(cls, v: Any) -> Any:
        if isinstance(v, (int, float)) and not isinstance(v, bool):
            return str(v)
        return v

    @field_validator("value")
    @classmethod
    def check_value(cls, v: str) -> str:
        return _strip_required(v, "value", 64)

    @field_validator("unit", "status")
    @classmethod
    def strip_text(cls, v: str) -> str:
        return v.strip()

    @field_validator("tone")
    @classmethod
    def check_tone(cls, v: str) -> str:
        cleaned = v.strip().lower()
        if cleaned not in VALID_VITAL_TONES:
            allowed = ", ".join(sorted(VALID_VITAL_TONES))
            raise ValueError(f"Invalid vital tone '{cleaned}'. Allowed: {allowed}")
        return cleaned

    @field_validator("history")
    @classmethod
    def check_history(cls, v: Optional[list[float | int]]) -> Optional[list[float | int]]:
        return _validate_vital_history(v)


class VitalOut(BaseModel):
    id: str
    member_id: str
    label: str
    value: str
    unit: str
    status: str
    tone: str
    history: list[float | int] = Field(default_factory=list)
    updated_at: str


# ---------------------------------------------------------------------------
# Backup Models
# ---------------------------------------------------------------------------


class BackupFileEntry(BaseModel):
    id: str
    owner_type: OwnerTypeLiteral
    owner_id: str
    name: str
    mime_type: str
    size_bytes: int
    uploaded_at: str
    content_b64: Optional[str] = None


class BackupMemberEntry(MemberBase):
    id: str
    created_at: str


class BackupPrescriptionEntry(PrescriptionCreate):
    id: str
    created_at: str


class BackupSummaryEntry(SummaryCreate):
    id: str
    created_at: str


class BackupDraftEntry(DraftCreate):
    id: str
    updated_at: str


class BackupVitalEntry(BaseModel):
    id: str
    member_id: str = Field(..., min_length=1, max_length=64)
    label: str = Field(..., min_length=1, max_length=120)
    value: str = Field(..., min_length=1, max_length=64)
    unit: str = Field(default="", max_length=32)
    status: str = Field(default="Normal", max_length=60)
    tone: str = Field(default="good", max_length=24)
    history: list[float | int] = Field(default_factory=list, max_length=100)
    updated_at: str

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: str) -> str:
        return validate_safe_id(v.strip())

    @field_validator("label")
    @classmethod
    def check_label(cls, v: str) -> str:
        return _strip_required(v, "label", 120)

    @field_validator("value")
    @classmethod
    def check_value(cls, v: str) -> str:
        return _strip_required(v, "value", 64)

    @field_validator("tone")
    @classmethod
    def check_tone(cls, v: str) -> str:
        cleaned = v.strip().lower()
        if cleaned not in VALID_VITAL_TONES:
            allowed = ", ".join(sorted(VALID_VITAL_TONES))
            raise ValueError(f"Invalid vital tone '{cleaned}'. Allowed: {allowed}")
        return cleaned

    @field_validator("history")
    @classmethod
    def check_history(cls, v: list[float | int]) -> list[float | int]:
        return _validate_vital_history(v) or []


class BackupPayload(BaseModel):
    version: int = 1
    exported_at: Optional[str] = None
    members: list[BackupMemberEntry] = Field(default_factory=list)
    prescriptions: list[BackupPrescriptionEntry] = Field(default_factory=list)
    dose_logs: list[DoseLogOut] = Field(default_factory=list)
    summaries: list[BackupSummaryEntry] = Field(default_factory=list)
    drafts: list[BackupDraftEntry] = Field(default_factory=list)
    vitals: list[BackupVitalEntry] = Field(default_factory=list)
    files: list[BackupFileEntry] = Field(default_factory=list)


# ---------------------------------------------------------------------------
# Authentication & User Preferences Models
# ---------------------------------------------------------------------------


def validate_auth_name(value: str) -> str:
    """Validate user display name: stripped, 2-60 chars, Latin/Devanagari letters, spaces, hyphens, dots only."""
    if not isinstance(value, str):
        raise ValueError("Name must be a string")
    cleaned = value.strip()
    if len(cleaned) < 2 or len(cleaned) > 60:
        raise ValueError("Name must be between 2 and 60 characters")
    if not _AUTH_NAME_ALLOWED_RE.match(cleaned):
        raise ValueError(
            "Name may only contain Latin or Devanagari letters, spaces, hyphens, and dots"
        )
    if not _AUTH_NAME_LETTER_RE.search(cleaned):
        raise ValueError("Name must contain at least one letter")
    return cleaned


def validate_country_code(value: Optional[str]) -> str:
    """Validate and normalize an E.164 country calling code (e.g. +977, +1, +91, +44, +61, +971)."""
    if value is None:
        return "+977"
    if not isinstance(value, str):
        raise ValueError("Country code must be a string")
    cleaned = value.strip()
    if not _COUNTRY_CODE_RE.match(cleaned):
        raise ValueError(
            "Invalid country_code; expected '+' followed by 1 to 3 digits (e.g. +977, +1, +91, +44)"
        )
    return cleaned if cleaned.startswith("+") else f"+{cleaned}"


def validate_and_normalize_phone(value: str, country_code: Optional[str] = "+977") -> str:
    """Validate and normalize local or full E.164 phone number with strict per-country digit checks.

    Rules:
    - +977 (Nepal): 10-digit mobile starting with 98 or 97 (+97798XXXXXXXX / +97797XXXXXXXX)
    - General E.164: 7-15 subscriber digits and 10-15 total digits, non-zero country calling code
    """
    if not isinstance(value, str):
        raise ValueError("Phone must be a string")
    cc = validate_country_code(country_code)
    cc_digits = cc[1:]

    raw = value.strip()
    if not raw or not _PHONE_CHARS_RE.match(raw):
        raise ValueError("Phone number contains invalid characters")

    has_plus = raw.startswith("+")
    digits = re.sub(r"\D", "", raw)
    if not digits:
        raise ValueError("Phone number must contain digits")

    # Full E.164 supplied directly in phone field
    if has_plus:
        if digits[0] == "0":
            raise ValueError("E.164 phone number country code cannot start with 0")
        if digits.startswith("977"):
            subscriber = digits[3:]
            if len(subscriber) == 10 and subscriber.startswith(("98", "97")):
                return f"+{digits}"
            raise ValueError(
                "Invalid Nepal mobile number; expected 10-digit 98/97 mobile (+97798... or +97797...)"
            )
        if not (10 <= len(digits) <= 15):
            raise ValueError("Invalid E.164 phone number; expected 10 to 15 total digits")
        if digits.startswith(cc_digits):
            sub_len = len(digits) - len(cc_digits)
            if not (7 <= sub_len <= 15):
                raise ValueError(f"Subscriber number for {cc} must be between 7 and 15 digits")
        return f"+{digits}"

    # Local digits combined with country_code
    if cc == "+977":
        subscriber = digits[3:] if (digits.startswith("977") and len(digits) == 13) else digits
        if len(subscriber) == 10 and subscriber.startswith(("98", "97")):
            return f"+977{subscriber}"
        raise ValueError(
            "Invalid Nepal mobile number; expected 10-digit 98/97 mobile or +97798.../97..."
        )

    if not (7 <= len(digits) <= 15):
        raise ValueError(
            f"Invalid local phone number for {cc}; expected 7 to 15 subscriber digits"
        )
    full_digits = f"{cc_digits}{digits}"
    if not (10 <= len(full_digits) <= 15):
        raise ValueError(
            f"Invalid phone number for {cc}; combined E.164 length must be 10 to 15 digits"
        )
    return f"+{full_digits}"


class AuthLoginRequest(BaseModel):
    name: str
    phone: str
    country_code: Optional[str] = Field(default="+977", max_length=8)
    lang: LangLiteral = "en"
    auth_provider: AuthProviderLiteral = "phone"

    @field_validator("name")
    @classmethod
    def check_name(cls, v: str) -> str:
        return validate_auth_name(v)

    @field_validator("country_code")
    @classmethod
    def check_country_code(cls, v: Optional[str]) -> str:
        return validate_country_code(v)

    @model_validator(mode="after")
    def normalize_phone_with_country_code(self) -> "AuthLoginRequest":
        self.country_code = validate_country_code(self.country_code)
        self.phone = validate_and_normalize_phone(self.phone, self.country_code)
        return self


class AuthPreferencesUpdate(BaseModel):
    lang: LangLiteral


class UserOut(BaseModel):
    id: str
    name: str
    phone: str
    auth_provider: str
    lang: LangLiteral
    created_at: str
    last_login_at: str


class AuthLoginResponse(BaseModel):
    token: str
    user: UserOut


class AuthMeResponse(BaseModel):
    user: UserOut


# ---------------------------------------------------------------------------
# Alerts, Ambulance GPS Sync, Auto-Draft Messages & Communications Models
# ---------------------------------------------------------------------------


def _validate_finite_float(v: Optional[float], field_name: str) -> Optional[float]:
    if v is None:
        return None
    if isinstance(v, bool) or not isinstance(v, (int, float)):
        raise ValueError(f"{field_name} must be a finite number")
    num = float(v)
    if not math.isfinite(num):
        raise ValueError(f"{field_name} must be finite")
    return num


class AlertCreate(BaseModel):
    member_id: Optional[str] = Field(default=None, max_length=64)
    category: AlertCategoryLiteral = "system"
    severity: AlertSeverityLiteral = "info"
    title: str = Field(..., min_length=1, max_length=200)
    message: str = Field(..., min_length=1, max_length=4000)
    action_type: str = Field(default="", max_length=64)
    action_payload: dict[str, Any] = Field(default_factory=dict)

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: Optional[str]) -> Optional[str]:
        if v is None or v.strip() == "":
            return None
        return validate_safe_id(v.strip())

    @field_validator("title")
    @classmethod
    def check_title(cls, v: str) -> str:
        return _strip_required(v, "title", 200)

    @field_validator("message")
    @classmethod
    def check_message(cls, v: str) -> str:
        return _strip_required(v, "message", 4000)

    @field_validator("action_type")
    @classmethod
    def strip_action_type(cls, v: str) -> str:
        return v.strip()


class AlertOut(BaseModel):
    id: str
    member_id: Optional[str] = None
    category: AlertCategoryLiteral
    severity: AlertSeverityLiteral
    title: str
    message: str
    action_type: str = ""
    action_payload: dict[str, Any] = Field(default_factory=dict)
    is_read: bool = False
    created_at: str


class AmbulanceSyncCreate(BaseModel):
    member_id: Optional[str] = Field(default=None, max_length=64)
    latitude: float = Field(..., ge=-90.0, le=90.0)
    longitude: float = Field(..., ge=-180.0, le=180.0)
    accuracy_m: Optional[float] = Field(default=None, ge=0.0, le=100000.0)
    landmark: str = Field(default="", max_length=300)
    notes: str = Field(default="", max_length=2000)
    ambulance_number: str = Field(default="102", min_length=1, max_length=32)
    eta_minutes: int = Field(default=7, ge=1, le=240)
    create_sos_draft: bool = Field(default=False)
    lang: LangLiteral = "en"

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: Optional[str]) -> Optional[str]:
        if v is None or v.strip() == "":
            return None
        return validate_safe_id(v.strip())

    @field_validator("latitude")
    @classmethod
    def check_lat(cls, v: float) -> float:
        val = _validate_finite_float(v, "latitude")
        assert val is not None
        if val < -90.0 or val > 90.0:
            raise ValueError("latitude must be between -90 and 90")
        return val

    @field_validator("longitude")
    @classmethod
    def check_lng(cls, v: float) -> float:
        val = _validate_finite_float(v, "longitude")
        assert val is not None
        if val < -180.0 or val > 180.0:
            raise ValueError("longitude must be between -180 and 180")
        return val

    @field_validator("accuracy_m")
    @classmethod
    def check_accuracy(cls, v: Optional[float]) -> Optional[float]:
        return _validate_finite_float(v, "accuracy_m")

    @field_validator("landmark", "notes")
    @classmethod
    def strip_text(cls, v: str) -> str:
        return v.strip()

    @field_validator("ambulance_number")
    @classmethod
    def check_ambulance_number(cls, v: str) -> str:
        return _strip_required(v, "ambulance_number", 32)


class AmbulanceStatusUpdate(BaseModel):
    status: DispatchStatusLiteral
    eta_minutes: Optional[int] = Field(default=None, ge=0, le=240)
    notes: Optional[str] = Field(default=None, max_length=2000)
    landmark: Optional[str] = Field(default=None, max_length=300)

    @field_validator("notes", "landmark")
    @classmethod
    def strip_opt_text(cls, v: Optional[str]) -> Optional[str]:
        return v.strip() if v is not None else None


class AmbulanceDispatchOut(BaseModel):
    id: str
    member_id: Optional[str] = None
    member_name: str
    blood_group: str
    ambulance_number: str
    latitude: float
    longitude: float
    accuracy_m: Optional[float] = None
    landmark: str
    maps_url: str
    status: DispatchStatusLiteral
    eta_minutes: Optional[int] = None
    notes: str
    created_at: str
    updated_at: str
    alert_id: Optional[str] = None
    draft_id: Optional[str] = None


class AutoDraftMessageRequest(BaseModel):
    member_id: str = Field(..., min_length=1, max_length=64)
    kind: AutoDraftKindLiteral
    prescription_id: Optional[str] = Field(default=None, max_length=64)
    slot: Optional[SlotLiteral] = None
    tone: AutoDraftToneLiteral = "gentle"
    lang: LangLiteral = "en"
    landmark: Optional[str] = Field(default=None, max_length=300)
    latitude: Optional[float] = Field(default=None, ge=-90.0, le=90.0)
    longitude: Optional[float] = Field(default=None, ge=-180.0, le=180.0)
    save_to_drafts: bool = Field(default=True)

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: str) -> str:
        return validate_safe_id(v.strip())

    @field_validator("prescription_id")
    @classmethod
    def check_prescription_id(cls, v: Optional[str]) -> Optional[str]:
        if v is None or v.strip() == "":
            return None
        return validate_safe_id(v.strip())

    @field_validator("landmark")
    @classmethod
    def strip_landmark(cls, v: Optional[str]) -> Optional[str]:
        return v.strip() if v is not None else None

    @field_validator("latitude")
    @classmethod
    def check_lat(cls, v: Optional[float]) -> Optional[float]:
        return _validate_finite_float(v, "latitude")

    @field_validator("longitude")
    @classmethod
    def check_lng(cls, v: Optional[float]) -> Optional[float]:
        return _validate_finite_float(v, "longitude")


class AutoDraftMessageResponse(BaseModel):
    draft_id: Optional[str] = None
    subject: str
    message: str
    recipient_phone: str
    whatsapp_url: str
    sms_url: str
    lang: LangLiteral
    tone: str


class CommunicationCreate(BaseModel):
    member_id: Optional[str] = Field(default=None, max_length=64)
    member_name: str = Field(default="", max_length=120)
    channel: CommChannelLiteral
    tone: CommToneLiteral = "gentle"
    lang: LangLiteral = "en"
    recipient_phone: str = Field(default="", max_length=32)
    subject: str = Field(default="", max_length=200)
    message: str = Field(..., min_length=1, max_length=4000)
    status: CommStatusLiteral = "sent"
    prescription_id: str = Field(default="", max_length=64)
    create_alert: bool = Field(default=False)

    @field_validator("member_id")
    @classmethod
    def check_member_id(cls, v: Optional[str]) -> Optional[str]:
        if v is None or v.strip() == "":
            return None
        return validate_safe_id(v.strip())

    @field_validator("prescription_id")
    @classmethod
    def check_prescription_id(cls, v: str) -> str:
        cleaned = v.strip()
        if not cleaned:
            return ""
        return validate_safe_id(cleaned)

    @field_validator("member_name", "recipient_phone", "subject")
    @classmethod
    def strip_text(cls, v: str) -> str:
        return v.strip()

    @field_validator("message")
    @classmethod
    def check_message(cls, v: str) -> str:
        return _strip_required(v, "message", 4000)


class CommunicationOut(BaseModel):
    id: str
    member_id: Optional[str] = None
    member_name: str
    channel: CommChannelLiteral
    tone: CommToneLiteral
    lang: LangLiteral
    recipient_phone: str
    subject: str
    message: str
    status: CommStatusLiteral
    prescription_id: str
    created_at: str
