"""Production FastAPI backend for Health App."""

from __future__ import annotations

import base64
import binascii
import datetime as dt
import json
import math
import os
import re
import secrets
import sqlite3
import time
import urllib.parse
import uuid
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Any, Optional

from fastapi import Body, FastAPI, File, Form, Header, HTTPException, Query, Request, Response, UploadFile, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import ValidationError

from app.database import (
    BACKEND_ROOT,
    get_uploads_dir,
    init_db,
    new_id,
    read_connection,
    safe_delete_storage_files,
    safe_resolve_upload_path,
    utc_now_iso,
    write_transaction,
)
from app.models import (
    AlertCreate,
    AlertOut,
    AllergyCheckRequest,
    AllergyCheckResponse,
    AmbulanceDispatchOut,
    AmbulanceStatusUpdate,
    AmbulanceSyncCreate,
    AuthLoginRequest,
    AuthLoginResponse,
    AuthMeResponse,
    AuthPreferencesUpdate,
    AutoDraftMessageRequest,
    AutoDraftMessageResponse,
    BackupPayload,
    CommunicationCreate,
    CommunicationOut,
    DoseLogOut,
    DoseToggleRequest,
    DoseToggleResponse,
    DraftCreate,
    DraftOut,
    DraftPublishResponse,
    DraftUpdate,
    FileOut,
    MemberCreate,
    MemberOut,
    MemberUpdate,
    PrescriptionCreate,
    PrescriptionOut,
    PrescriptionStatusUpdate,
    PrescriptionUpdate,
    RefillRequest,
    SummaryCreate,
    SummaryOut,
    SummaryUpdate,
    VitalOut,
    VitalUpsertRequest,
    validate_iso_date,
    validate_safe_id,
)

MAX_UPLOAD_BYTES = 15 * 1024 * 1024  # 15 MB strict limit
UPLOAD_CHUNK_SIZE = 64 * 1024  # 64 KB streaming chunks

ALLOWED_MIME_TO_EXT: dict[str, str] = {
    "application/pdf": ".pdf",
    "image/jpeg": ".jpg",
    "image/png": ".png",
    "image/webp": ".webp",
    "image/gif": ".gif",
    "image/heic": ".heic",
    "image/heif": ".heif",
    "text/plain": ".txt",
    "text/csv": ".csv",
    "application/msword": ".doc",
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document": ".docx",
}

OWNER_TABLE_MAP: dict[str, str] = {
    "prescription": "prescriptions",
    "summary": "summaries",
    "draft": "drafts",
    "member": "members",
}

_FILENAME_SAFE_RE = re.compile(r"[^\w.\- ()]+")
_VITAL_NUM_RE = re.compile(r"-?\d+(?:\.\d+)?")
MAX_VITAL_HISTORY_POINTS = 30
NEPAL_TZ = dt.timezone(dt.timedelta(hours=5, minutes=45))

SLOT_SCHEDULE_TIMES: dict[str, tuple[str, int]] = {
    "morning": ("08:00", 9),
    "afternoon": ("13:00", 14),
    "evening": ("18:00", 19),
    "night": ("21:00", 22),
}

SLOT_LABELS_NE: dict[str, str] = {
    "morning": "बिहान",
    "afternoon": "दिउँसो",
    "evening": "साँझ",
    "night": "राति",
}

NEPAL_BLOOD_COMPATIBILITY: dict[str, dict[str, Any]] = {
    "O-": {
        "can_receive_from": ["O-"],
        "can_donate_to": ["O-", "O+", "A-", "A+", "B-", "B+", "AB-", "AB+"],
        "role": "Universal Red Cell Donor",
    },
    "O+": {
        "can_receive_from": ["O-", "O+"],
        "can_donate_to": ["O+", "A+", "B+", "AB+"],
        "role": "Group O Positive",
    },
    "A-": {
        "can_receive_from": ["O-", "A-"],
        "can_donate_to": ["A-", "A+", "AB-", "AB+"],
        "role": "Group A Negative",
    },
    "A+": {
        "can_receive_from": ["O-", "O+", "A-", "A+"],
        "can_donate_to": ["A+", "AB+"],
        "role": "Group A Positive",
    },
    "B-": {
        "can_receive_from": ["O-", "B-"],
        "can_donate_to": ["B-", "B+", "AB-", "AB+"],
        "role": "Group B Negative",
    },
    "B+": {
        "can_receive_from": ["O-", "O+", "B-", "B+"],
        "can_donate_to": ["B+", "AB+"],
        "role": "Group B Positive",
    },
    "AB-": {
        "can_receive_from": ["O-", "A-", "B-", "AB-"],
        "can_donate_to": ["AB-", "AB+"],
        "role": "Universal Plasma Donor",
    },
    "AB+": {
        "can_receive_from": ["O-", "O+", "A-", "A+", "B-", "B+", "AB-", "AB+"],
        "can_donate_to": ["AB+"],
        "role": "Universal Red Cell Recipient",
    },
}

NEPAL_EMERGENCY_DIRECTORY: dict[str, Any] = {
    "country": "Nepal",
    "country_code": "+977",
    "hotlines": [
        {
            "id": "ambulance",
            "name": "National Ambulance (Nepal Ambulance Service)",
            "name_ne": "राष्ट्रिय एम्बुलेन्स सेवा",
            "number": "102",
            "category": "ambulance",
            "available_24x7": True,
        },
        {
            "id": "police",
            "name": "Nepal Police Emergency",
            "name_ne": "नेपाल प्रहरी",
            "number": "100",
            "category": "police",
            "available_24x7": True,
        },
        {
            "id": "fire",
            "name": "Fire Brigade (Damkal)",
            "name_ne": "दमकल सेवा",
            "number": "101",
            "category": "fire",
            "available_24x7": True,
        },
        {
            "id": "traffic",
            "name": "Traffic Police",
            "name_ne": "ट्राफिक प्रहरी",
            "number": "103",
            "category": "traffic",
            "available_24x7": True,
        },
        {
            "id": "health_ministry",
            "name": "Ministry of Health (Hello Swasthya)",
            "name_ne": "स्वास्थ्य मन्त्रालय (हेलो स्वास्थ्य)",
            "number": "1115",
            "category": "health",
            "available_24x7": True,
        },
        {
            "id": "hams_ambulance",
            "name": "HAMS Hospital 24/7 Road Ambulance",
            "name_ne": "ह्याम्स अस्पताल २४/७ एम्बुलेन्स",
            "number": "+977-9801904640",
            "category": "ambulance",
            "available_24x7": True,
        },
        {
            "id": "hams_heli_rescue",
            "name": "HAMS Hospital 24/7 Heli Rescue (HEMS)",
            "name_ne": "ह्याम्स अस्पताल २४/७ हेलि उद्धार",
            "number": "+977-9801904643",
            "category": "heli_rescue",
            "available_24x7": True,
        },
    ],
    "blood_banks": [
        {
            "id": "nrcs_central",
            "name": "Nepal Red Cross Central Blood Bank",
            "name_ne": "नेपाल रेडक्रस केन्द्रीय रक्तसञ्चार सेवा",
            "city": "Kathmandu",
            "phone": "+977-1-4288485",
            "available_24x7": True,
        }
    ],
    "hospitals": [
        {
            "id": "hams",
            "name": "HAMS Hospital (Hospital for Advanced Medicine & Surgery)",
            "area": "Dhumbarahi, Kathmandu",
            "location": "Dhumbarahi, Kathmandu",
            "phone": "+977-1-4377404",
            "alt_phone": "+977-1-4377704",
            "ambulance_phone": "+977-9801904640",
            "heli_rescue_phone": "+977-9801904643",
            "services": "24/7 ER, Ground Ambulance & Heli Rescue",
            "emergency_24x7": True,
        },
        {
            "id": "tuth",
            "name": "TUTH (Tribhuvan University Teaching Hospital)",
            "area": "Maharajgunj, Kathmandu",
            "phone": "+977-1-4412303",
            "emergency_24x7": True,
        },
        {
            "id": "bir",
            "name": "Bir Hospital",
            "area": "Mahaboudha, Kathmandu",
            "phone": "+977-1-4221119",
            "emergency_24x7": True,
        },
        {
            "id": "patan",
            "name": "Patan Hospital",
            "area": "Lagankhel, Lalitpur",
            "phone": "+977-1-5522266",
            "emergency_24x7": True,
        },
        {
            "id": "norvic",
            "name": "Norvic International Hospital",
            "area": "Thapathali, Kathmandu",
            "phone": "+977-1-5970032",
            "emergency_24x7": True,
        },
        {
            "id": "grande",
            "name": "Grande International Hospital",
            "area": "Dhapasi, Kathmandu",
            "phone": "+977-1-5159266",
            "emergency_24x7": True,
        },
    ],
    "blood_compatibility": NEPAL_BLOOD_COMPATIBILITY,
}

# Clinical drug-allergy cross-reactivity rules (Medisafe / MyChart safety standard)
DRUG_ALLERGY_CLASS_RULES: tuple[dict[str, Any], ...] = (
    {
        "drug_class": "Penicillin / Beta-Lactam",
        "severity": "critical",
        "triggers": ("penicillin", "beta-lactam", "betalactam", "amoxicillin", "ampicillin"),
        "members": (
            "penicillin",
            "amoxicillin",
            "ampicillin",
            "augmentin",
            "piperacillin",
            "amoxyclav",
            "co-amoxiclav",
            "dicloxacillin",
            "nafcillin",
            "oxacillin",
            "cloxacillin",
            "flucloxacillin",
        ),
    },
    {
        "drug_class": "Sulfonamide (Sulfa)",
        "severity": "critical",
        "triggers": ("sulfa", "sulfonamide", "sulfonamides"),
        "members": (
            "sulfamethoxazole",
            "bactrim",
            "cotrimoxazole",
            "co-trimoxazole",
            "septra",
            "sulfasalazine",
            "sulfadiazine",
            "sulfisoxazole",
            "trimethoprim-sulfamethoxazole",
            "dapsone",
        ),
    },
    {
        "drug_class": "NSAID / Salicylate",
        "severity": "high",
        "triggers": ("nsaid", "nsaids", "aspirin", "salicylate", "ibuprofen", "naproxen"),
        "members": (
            "aspirin",
            "ibuprofen",
            "naproxen",
            "diclofenac",
            "ketorolac",
            "indomethacin",
            "meloxicam",
            "piroxicam",
            "celecoxib",
            "aceclofenac",
            "mefenamic",
            "advil",
            "motrin",
            "aleve",
            "voltaren",
        ),
    },
    {
        "drug_class": "Cephalosporin",
        "severity": "high",
        "triggers": ("cephalosporin", "cephalosporins", "cephalexin", "ceftriaxone"),
        "members": (
            "cephalexin",
            "ceftriaxone",
            "cefixime",
            "cefuroxime",
            "cefazolin",
            "cefdinir",
            "cefepime",
            "cefpodoxime",
        ),
    },
    {
        "drug_class": "Macrolide",
        "severity": "high",
        "triggers": ("macrolide", "erythromycin", "azithromycin", "clarithromycin"),
        "members": ("azithromycin", "erythromycin", "clarithromycin"),
    },
    {
        "drug_class": "Fluoroquinolone",
        "severity": "high",
        "triggers": ("fluoroquinolone", "quinolone", "ciprofloxacin", "levofloxacin"),
        "members": ("ciprofloxacin", "levofloxacin", "ofloxacin", "moxifloxacin", "norfloxacin"),
    },
    {
        "drug_class": "Opioid",
        "severity": "critical",
        "triggers": ("opioid", "codeine", "morphine", "tramadol"),
        "members": ("codeine", "morphine", "tramadol", "oxycodone", "hydrocodone", "fentanyl"),
    },
)


def check_drug_allergy_conflicts(allergies: list[str], med_name: str) -> list[dict[str, Any]]:
    """Check a medication name against recorded member allergies.

    Detects both direct substring matches and clinical drug-class cross-reactivity
    (e.g., Penicillin -> Amoxicillin/Augmentin, Sulfa -> Bactrim/Sulfamethoxazole,
    NSAID/Aspirin -> Ibuprofen/Naproxen/Diclofenac/Ketorolac).
    """
    med_clean = (med_name or "").strip()
    med_lower = med_clean.lower()
    if not med_lower or not allergies:
        return []

    warnings: list[dict[str, Any]] = []
    seen_keys: set[tuple[str, str]] = set()

    for raw_allergy in allergies:
        allergy_clean = (raw_allergy or "").strip()
        allergy_lower = allergy_clean.lower()
        if not allergy_lower:
            continue

        allergy_core = re.sub(r"\b(drugs?|allergy|allergies|medication|medications)\b", "", allergy_lower).strip()
        matched_class: Optional[dict[str, Any]] = None
        for rule in DRUG_ALLERGY_CLASS_RULES:
            if any(trigger in allergy_lower for trigger in rule["triggers"]) and any(
                member_drug in med_lower for member_drug in rule["members"]
            ):
                matched_class = rule
                break

        direct_match = (
            allergy_lower in med_lower
            or (len(allergy_core) >= 3 and allergy_core in med_lower)
            or (len(med_lower) >= 3 and med_lower in allergy_lower)
        )

        # If direct substring match (e.g., "Penicillin" in "Penicillin VK"), treat as direct;
        # if only triggered by drug class (e.g., "Penicillin" -> "Amoxicillin" or "Sulfa drugs" -> "Bactrim"),
        # treat as cross-reactivity. For "Sulfa drugs" -> "Sulfamethoxazole", prefer cross-reactivity
        # with drug_class metadata unless the full allergy string directly matches.
        is_strict_direct = allergy_lower in med_lower or (
            len(med_lower) >= 3 and med_lower in allergy_lower
        )

        key = (allergy_lower, med_lower)
        if key in seen_keys:
            continue

        if is_strict_direct:
            seen_keys.add(key)
            drug_class = matched_class["drug_class"] if matched_class else ""
            warnings.append(
                {
                    "allergy": allergy_clean,
                    "medicine": med_clean,
                    "match_type": "direct",
                    "drug_class": drug_class,
                    "severity": "critical",
                    "message": (
                        f"Direct allergy conflict: {med_clean} matches recorded allergy '{allergy_clean}'."
                    ),
                }
            )
        elif matched_class is not None:
            seen_keys.add(key)
            drug_class = matched_class["drug_class"]
            warnings.append(
                {
                    "allergy": allergy_clean,
                    "medicine": med_clean,
                    "match_type": "cross_reactivity",
                    "drug_class": drug_class,
                    "severity": matched_class["severity"],
                    "message": (
                        f"Cross-reactivity warning ({drug_class}): {med_clean} may trigger an allergic "
                        f"reaction due to recorded '{allergy_clean}' allergy."
                    ),
                }
            )
        elif direct_match:
            seen_keys.add(key)
            warnings.append(
                {
                    "allergy": allergy_clean,
                    "medicine": med_clean,
                    "match_type": "direct",
                    "drug_class": "",
                    "severity": "critical",
                    "message": (
                        f"Direct allergy conflict: {med_clean} matches recorded allergy '{allergy_clean}'."
                    ),
                }
            )

    return warnings


# ---------------------------------------------------------------------------
# Serialization Helpers
# ---------------------------------------------------------------------------


def _normalize_mime(raw_mime: Optional[str]) -> str:
    if not raw_mime:
        return ""
    return raw_mime.split(";", 1)[0].strip().lower()


def _sanitize_display_filename(raw_name: Optional[str]) -> str:
    base = Path(raw_name or "attachment").name.strip()
    cleaned = _FILENAME_SAFE_RE.sub("_", base).strip("._ ")
    if not cleaned:
        cleaned = "attachment"
    return cleaned[:200]


def _check_id_or_400(raw_id: str) -> str:
    try:
        return validate_safe_id(raw_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc


def _row_to_file(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "id": row["id"],
        "owner_type": row["owner_type"],
        "owner_id": row["owner_id"],
        "name": row["name"],
        "mime_type": row["mime_type"],
        "size_bytes": row["size_bytes"],
        "uploaded_at": row["uploaded_at"],
        "url": f"/api/files/{row['id']}",
    }


def _row_to_member(row: sqlite3.Row) -> dict[str, Any]:
    keys = row.keys()
    return {
        "id": row["id"],
        "name": row["name"],
        "relation": row["relation"],
        "blood_group": row["blood_group"],
        "allergies": json.loads(row["allergies_json"] or "[]"),
        "notes": row["notes"],
        "color_idx": row["color_idx"],
        "phone": row["phone"] if "phone" in keys else "",
        "emergency_contact_name": row["emergency_contact_name"] if "emergency_contact_name" in keys else "",
        "emergency_contact_phone": row["emergency_contact_phone"] if "emergency_contact_phone" in keys else "",
        "created_at": row["created_at"],
    }


def _row_to_alert(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "id": row["id"],
        "member_id": row["member_id"],
        "category": row["category"],
        "severity": row["severity"],
        "title": row["title"],
        "message": row["message"],
        "action_type": row["action_type"],
        "action_payload": json.loads(row["action_payload_json"] or "{}"),
        "is_read": bool(row["is_read"]),
        "created_at": row["created_at"],
    }


def _row_to_dispatch(
    row: sqlite3.Row,
    alert_id: Optional[str] = None,
    draft_id: Optional[str] = None,
) -> dict[str, Any]:
    return {
        "id": row["id"],
        "member_id": row["member_id"],
        "member_name": row["member_name"],
        "blood_group": row["blood_group"],
        "ambulance_number": row["ambulance_number"],
        "latitude": row["latitude"],
        "longitude": row["longitude"],
        "accuracy_m": row["accuracy_m"],
        "landmark": row["landmark"],
        "maps_url": row["maps_url"],
        "status": row["status"],
        "eta_minutes": row["eta_minutes"],
        "notes": row["notes"],
        "created_at": row["created_at"],
        "updated_at": row["updated_at"],
        "alert_id": alert_id,
        "draft_id": draft_id,
    }


def _row_to_communication(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "id": row["id"],
        "member_id": row["member_id"],
        "member_name": row["member_name"],
        "channel": row["channel"],
        "tone": row["tone"],
        "lang": row["lang"],
        "recipient_phone": row["recipient_phone"],
        "subject": row["subject"],
        "message": row["message"],
        "status": row["status"],
        "prescription_id": row["prescription_id"],
        "created_at": row["created_at"],
    }


def _build_messaging_urls(recipient_phone: str, message: str) -> tuple[str, str]:
    digits = re.sub(r"\D", "", recipient_phone or "")
    encoded = urllib.parse.quote(message, safe="")
    whatsapp_url = f"https://wa.me/{digits}?text={encoded}" if digits else f"https://wa.me/?text={encoded}"
    sms_target = re.sub(r"[^\d+]", "", recipient_phone or "")
    sms_url = f"sms:{sms_target}?body={encoded}" if sms_target else f"sms:?body={encoded}"
    return whatsapp_url, sms_url


def _compose_auto_draft(
    member: dict[str, Any],
    kind: str,
    tone: str,
    lang: str,
    prescription: Optional[dict[str, Any]] = None,
    slot: Optional[str] = None,
    landmark: Optional[str] = None,
    latitude: Optional[float] = None,
    longitude: Optional[float] = None,
) -> dict[str, Any]:
    name = member["name"]
    blood_group = member.get("blood_group") or "Unknown"
    allergies_list = member.get("allergies") or []
    allergies_en = ", ".join(allergies_list) if allergies_list else "None recorded"
    allergies_ne = ", ".join(allergies_list) if allergies_list else "कुनै एलर्जी दर्ता छैन"
    maps_url = (
        f"https://maps.google.com/?q={latitude},{longitude}"
        if latitude is not None and longitude is not None
        else ""
    )
    landmark_clean = (landmark or "").strip()

    med_name = prescription["name"] if prescription else "scheduled medication"
    med_dosage = prescription.get("dosage", "") if prescription else ""
    med_label = f"{med_name} {med_dosage}".strip()
    meal_rule = prescription.get("meal_rule", "") if prescription else ""
    slot_key = slot or ((prescription.get("slots") or ["morning"])[0] if prescription else "morning")
    slot_time = SLOT_SCHEDULE_TIMES.get(slot_key, ("08:00", 9))[0]
    slot_ne = SLOT_LABELS_NE.get(slot_key, slot_key)

    if kind == "missed_dose":
        recipient_phone = member.get("phone") or member.get("emergency_contact_phone") or ""
        if lang == "ne":
            subject = f"औषधि सम्झना: {name} — {med_label}"
            if tone == "urgent":
                message = (
                    f"अति आवश्यक सम्झना: नमस्ते {name}, तपाईंको {slot_ne} ({slot_time}) को "
                    f"{med_label} औषधि अझै लिइएको देखिँदैन। "
                    f"{('(' + meal_rule + ') ') if meal_rule else ''}"
                    f"कृपया तुरुन्त औषधि लिनुहोस् र Health App मा जानकारी दिनुहोस्।"
                )
            elif tone == "sos":
                message = (
                    f"SOS हेरचाह सूचना: {name} ले {slot_ne} ({slot_time}) को {med_label} औषधि लिनुभएको छैन। "
                    f"रक्त समूह: {blood_group} | एलर्जी: {allergies_ne}। "
                    f"कृपया तुरुन्त सम्पर्क गरी अवस्था जाँच गर्नुहोस्।"
                )
            else:
                message = (
                    f"नमस्ते {name}, तपाईंको {slot_ne} ({slot_time}) को {med_label} औषधि खाने समय भइसकेको छ। "
                    f"{('नियम: ' + meal_rule + '। ') if meal_rule else ''}"
                    f"कृपया समयमै औषधि लिनुहोस् र Health App मा अपडेट गर्नुहोस्।"
                )
        else:
            subject = f"Medication Reminder: {name} — {med_label}"
            if tone == "urgent":
                message = (
                    f"Urgent Reminder: Hi {name}, your {slot_key} ({slot_time}) dose of {med_label} "
                    f"is overdue. {('Rule: ' + meal_rule + '. ') if meal_rule else ''}"
                    f"Please take it as soon as possible and confirm in Health App."
                )
            elif tone == "sos":
                message = (
                    f"SOS Caregiver Alert: {name} has missed their {slot_key} ({slot_time}) dose of {med_label}. "
                    f"Blood Group: {blood_group} | Allergies: {allergies_en}. "
                    f"Please check in immediately."
                )
            else:
                message = (
                    f"Hi {name}, gentle reminder to take your {slot_key} ({slot_time}) dose of {med_label}. "
                    f"{('Note: ' + meal_rule + '. ') if meal_rule else ''}"
                    f"Please mark it taken in Health App once done."
                )
    elif kind == "blood_request":
        recipient_phone = member.get("emergency_contact_phone") or member.get("phone") or ""
        compat = NEPAL_BLOOD_COMPATIBILITY.get(blood_group, {})
        donors = ", ".join(compat.get("can_receive_from", [blood_group]))
        loc_parts = [p for p in [landmark_clean, maps_url] if p]
        loc_text = " | ".join(loc_parts)
        if lang == "ne":
            subject = f"अति आवश्यक रगत अनुरोध ({blood_group}) — {name}"
            message = (
                f"अति आवश्यक रगत सहयोग अनुरोध! बिरामी: {name} | आवश्यक रक्त समूह: {blood_group} "
                f"(मिल्ने दाता समूह: {donors}) | एलर्जी: {allergies_ne}। "
                f"{('स्थान: ' + loc_text + '। ') if loc_text else ''}"
                f"नेपाल रेडक्रस केन्द्रीय रक्तसञ्चार: +977-1-4288485 | राष्ट्रिय एम्बुलेन्स: 102।"
            )
        else:
            subject = f"Urgent Blood Request ({blood_group}) — {name}"
            message = (
                f"URGENT BLOOD REQUEST for {name}. Required Blood Group: {blood_group} "
                f"(Compatible Donors: {donors}). Allergies: {allergies_en}. "
                f"{('Location: ' + loc_text + '. ') if loc_text else ''}"
                f"Nepal Red Cross Central Blood Bank: +977-1-4288485 | National Ambulance: 102."
            )
    else:  # sos
        recipient_phone = member.get("emergency_contact_phone") or member.get("phone") or ""
        loc_parts = [p for p in [landmark_clean, maps_url] if p]
        loc_text = " | ".join(loc_parts)
        if lang == "ne":
            subject = f"SOS आपतकालीन सहायता — {name} ({blood_group})"
            message = (
                f"SOS आपतकालीन सूचना! {name} लाई तत्काल चिकित्सकीय सहायता आवश्यक छ। "
                f"रक्त समूह: {blood_group} | एलर्जी: {allergies_ne}। "
                f"{('सम्पर्क: ' + member.get('phone') + '। ') if member.get('phone') else ''}"
                f"{('स्थान / GPS: ' + loc_text + '। ') if loc_text else ''}"
                f"नेपाल राष्ट्रिय एम्बुलेन्स: 102 | प्रहरी: 100।"
            )
        else:
            subject = f"SOS Medical Emergency — {name} ({blood_group})"
            message = (
                f"SOS MEDICAL EMERGENCY! {name} needs immediate medical assistance. "
                f"Blood Group: {blood_group} | Allergies: {allergies_en}. "
                f"{('Patient Phone: ' + member.get('phone') + '. ') if member.get('phone') else ''}"
                f"{('Location / GPS: ' + loc_text + '. ') if loc_text else ''}"
                f"Nepal National Ambulance: 102 | Police: 100."
            )

    whatsapp_url, sms_url = _build_messaging_urls(recipient_phone, message)
    return {
        "subject": subject,
        "message": message,
        "recipient_phone": recipient_phone,
        "whatsapp_url": whatsapp_url,
        "sms_url": sms_url,
        "maps_url": maps_url,
        "lang": lang,
        "tone": tone,
    }


def _compute_overdue_meds(
    members: list[dict[str, Any]],
    prescriptions: list[dict[str, Any]],
    dose_logs: list[dict[str, Any]],
    target_date: str,
    simulate: bool = False,
    member_id: Optional[str] = None,
) -> list[dict[str, Any]]:
    members_by_id = {m["id"]: m for m in members}
    taken_keys = {
        (d["prescription_id"], d["slot"])
        for d in dose_logs
        if d["date"] == target_date
    }
    today_iso = dt.date.today().isoformat()
    current_hour_npt = dt.datetime.now(NEPAL_TZ).hour

    overdue_items: list[dict[str, Any]] = []
    for rx in prescriptions:
        if not rx.get("active", True):
            continue
        if member_id is not None and rx["member_id"] != member_id:
            continue
        member = members_by_id.get(rx["member_id"])
        if member is None:
            continue
        for slot in rx.get("slots", []):
            if (rx["id"], slot) in taken_keys:
                continue
            scheduled_time, cutoff_hour = SLOT_SCHEDULE_TIMES.get(slot, ("08:00", 9))
            is_overdue = False
            if simulate:
                is_overdue = True
            elif target_date < today_iso:
                is_overdue = True
            elif target_date == today_iso and current_hour_npt >= cutoff_hour:
                is_overdue = True

            if not is_overdue:
                continue

            draft_en = _compose_auto_draft(
                member=member,
                kind="missed_dose",
                tone="gentle",
                lang="en",
                prescription=rx,
                slot=slot,
            )["message"]
            draft_ne = _compose_auto_draft(
                member=member,
                kind="missed_dose",
                tone="gentle",
                lang="ne",
                prescription=rx,
                slot=slot,
            )["message"]

            overdue_items.append(
                {
                    "member_id": member["id"],
                    "member_name": member["name"],
                    "member_phone": member.get("phone", ""),
                    "emergency_contact_phone": member.get("emergency_contact_phone", ""),
                    "blood_group": member.get("blood_group", ""),
                    "prescription_id": rx["id"],
                    "med_name": rx["name"],
                    "dosage": rx.get("dosage", ""),
                    "slot": slot,
                    "scheduled_time": scheduled_time,
                    "meal_rule": rx.get("meal_rule", ""),
                    "date": target_date,
                    "suggested_draft_en": draft_en,
                    "suggested_draft_ne": draft_ne,
                }
            )
    return overdue_items


def _row_to_prescription(row: sqlite3.Row, files: Optional[list[dict[str, Any]]] = None) -> dict[str, Any]:
    keys = row.keys()
    raw_supply = row["supply_days"] if "supply_days" in keys and row["supply_days"] is not None else 30
    raw_threshold = (
        row["refill_threshold"] if "refill_threshold" in keys and row["refill_threshold"] is not None else 7
    )
    return {
        "id": row["id"],
        "member_id": row["member_id"],
        "name": row["name"],
        "dosage": row["dosage"],
        "slots": json.loads(row["slots_json"] or "[]"),
        "meal_rule": row["meal_rule"],
        "doctor": row["doctor"],
        "notes": row["notes"],
        "active": bool(row["active"]),
        "supply_days": int(raw_supply),
        "refill_threshold": int(raw_threshold),
        "created_at": row["created_at"],
        "files": files if files is not None else [],
    }


def _row_to_summary(row: sqlite3.Row, files: Optional[list[dict[str, Any]]] = None) -> dict[str, Any]:
    return {
        "id": row["id"],
        "member_id": row["member_id"],
        "title": row["title"],
        "category": row["category"],
        "date": row["date"],
        "provider": row["provider"],
        "notes": row["notes"],
        "created_at": row["created_at"],
        "files": files if files is not None else [],
    }


def _row_to_draft(row: sqlite3.Row, files: Optional[list[dict[str, Any]]] = None) -> dict[str, Any]:
    return {
        "id": row["id"],
        "kind": row["kind"],
        "member_id": row["member_id"],
        "title": row["title"],
        "payload": json.loads(row["payload_json"] or "{}"),
        "updated_at": row["updated_at"],
        "files": files if files is not None else [],
    }


def _row_to_dose_log(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "date": row["date"],
        "prescription_id": row["prescription_id"],
        "slot": row["slot"],
        "taken_at": row["taken_at"],
    }


def _row_to_user(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "id": row["id"],
        "name": row["name"],
        "phone": row["phone"],
        "auth_provider": row["auth_provider"],
        "lang": row["lang"],
        "created_at": row["created_at"],
        "last_login_at": row["last_login_at"],
    }


def _extract_vital_numeric(raw_value: str) -> Optional[int | float]:
    """Extract the leading numeric value (e.g. systolic BP from '124/78') for trend history."""
    match = _VITAL_NUM_RE.search(raw_value)
    if not match:
        return None
    num = float(match.group(0))
    if not math.isfinite(num):
        return None
    return int(num) if num.is_integer() else round(num, 2)


def _row_to_vital(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "id": row["id"],
        "member_id": row["member_id"],
        "label": row["label"],
        "value": row["value"],
        "unit": row["unit"],
        "status": row["status"],
        "tone": row["tone"],
        "history": json.loads(row["history_json"] or "[]"),
        "updated_at": row["updated_at"],
    }


def _extract_bearer_token(authorization: Optional[str]) -> str:
    if not authorization:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Missing Authorization header",
            headers={"WWW-Authenticate": "Bearer"},
        )
    parts = authorization.strip().split(None, 1)
    if len(parts) != 2 or parts[0].lower() != "bearer" or not parts[1].strip():
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid Authorization header; expected 'Bearer <token>'",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return parts[1].strip()


def _get_web_dir() -> Path:
    env_web = os.environ.get("HEALTH_APP_WEB_DIR", "").strip()
    if env_web:
        return Path(env_web).expanduser().resolve()
    return (BACKEND_ROOT.parent / "web").resolve()


def _serve_web_file(
    filename: str,
    media_type: str,
    extra_headers: Optional[dict[str, str]] = None,
) -> FileResponse:
    web_dir = _get_web_dir()
    target = (web_dir / filename).resolve()
    if not target.is_relative_to(web_dir) or not target.is_file():
        raise HTTPException(status_code=404, detail=f"Asset '{filename}' not found")
    return FileResponse(path=str(target), media_type=media_type, headers=extra_headers)


def _group_files_by_owner(conn: sqlite3.Connection) -> dict[tuple[str, str], list[dict[str, Any]]]:
    rows = conn.execute("SELECT * FROM files ORDER BY uploaded_at ASC").fetchall()
    grouped: dict[tuple[str, str], list[dict[str, Any]]] = {}
    for row in rows:
        key = (row["owner_type"], row["owner_id"])
        grouped.setdefault(key, []).append(_row_to_file(row))
    return grouped


def _get_files_for_owner(conn: sqlite3.Connection, owner_type: str, owner_id: str) -> list[dict[str, Any]]:
    rows = conn.execute(
        "SELECT * FROM files WHERE owner_type = ? AND owner_id = ? ORDER BY uploaded_at ASC",
        (owner_type, owner_id),
    ).fetchall()
    return [_row_to_file(r) for r in rows]


def _ensure_member_exists(conn: sqlite3.Connection, member_id: str, not_found_status: int = 404) -> None:
    exists = conn.execute("SELECT 1 FROM members WHERE id = ?", (member_id,)).fetchone()
    if exists is None:
        raise HTTPException(
            status_code=not_found_status,
            detail=f"Member '{member_id}' not found",
        )


# ---------------------------------------------------------------------------
# FastAPI Application Factory
# ---------------------------------------------------------------------------


def create_app() -> FastAPI:
    @asynccontextmanager
    async def lifespan(_app: FastAPI):
        init_db()
        yield

    application = FastAPI(
        title="Health App API",
        version="1.0.0",
        description="Production FastAPI backend for family Health App with persistent SQLite storage, drafts lifecycle, and secure file attachments.",
        lifespan=lifespan,
    )

    # CORS configuration
    raw_origins = os.environ.get("HEALTH_APP_CORS_ORIGINS", "*").strip()
    allow_origins = [o.strip() for o in raw_origins.split(",") if o.strip()] if raw_origins else ["*"]
    application.add_middleware(
        CORSMiddleware,
        allow_origins=allow_origins,
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    # Security headers middleware
    @application.middleware("http")
    async def add_security_headers(request: Request, call_next) -> Response:
        response: Response = await call_next(request)
        response.headers["X-Content-Type-Options"] = "nosniff"
        response.headers["X-Frame-Options"] = "DENY"
        response.headers["Referrer-Policy"] = "no-referrer"
        response.headers["Permissions-Policy"] = "camera=(), microphone=(), geolocation=(self)"
        return response

    # -----------------------------------------------------------------------
    # Health & Bootstrap
    # -----------------------------------------------------------------------

    @application.get("/api/health")
    def health_check() -> dict[str, Any]:
        t0 = time.perf_counter()
        with read_connection() as conn:
            conn.execute("SELECT 1").fetchone()
        db_ms = round((time.perf_counter() - t0) * 1000.0, 3)
        return {"status": "ok", "app": "Health App", "db_ms": db_ms}

    @application.get("/api/bootstrap")
    def bootstrap() -> dict[str, Any]:
        today_iso = dt.date.today().isoformat()
        with read_connection() as conn:
            files_map = _group_files_by_owner(conn)
            members = [
                _row_to_member(r)
                for r in conn.execute("SELECT * FROM members ORDER BY created_at ASC, name ASC").fetchall()
            ]
            prescriptions = [
                _row_to_prescription(r, files_map.get(("prescription", r["id"]), []))
                for r in conn.execute("SELECT * FROM prescriptions ORDER BY created_at ASC, name ASC").fetchall()
            ]
            summaries = [
                _row_to_summary(r, files_map.get(("summary", r["id"]), []))
                for r in conn.execute("SELECT * FROM summaries ORDER BY date DESC, created_at DESC").fetchall()
            ]
            drafts = [
                _row_to_draft(r, files_map.get(("draft", r["id"]), []))
                for r in conn.execute("SELECT * FROM drafts ORDER BY updated_at DESC").fetchall()
            ]
            dose_logs = [
                _row_to_dose_log(r)
                for r in conn.execute("SELECT * FROM dose_logs ORDER BY date DESC, taken_at DESC").fetchall()
            ]
            vitals = [
                _row_to_vital(r)
                for r in conn.execute("SELECT * FROM vitals ORDER BY updated_at DESC, label ASC").fetchall()
            ]
            alerts = [
                _row_to_alert(r)
                for r in conn.execute("SELECT * FROM alerts ORDER BY created_at DESC, rowid DESC").fetchall()
            ]
            dispatches = [
                _row_to_dispatch(r)
                for r in conn.execute(
                    "SELECT * FROM ambulance_dispatches ORDER BY created_at DESC, rowid DESC"
                ).fetchall()
            ]
            communications = [
                _row_to_communication(r)
                for r in conn.execute(
                    "SELECT * FROM communications ORDER BY created_at DESC, rowid DESC"
                ).fetchall()
            ]
        overdue_meds = _compute_overdue_meds(
            members=members,
            prescriptions=prescriptions,
            dose_logs=dose_logs,
            target_date=today_iso,
            simulate=False,
        )
        return {
            "members": members,
            "prescriptions": prescriptions,
            "summaries": summaries,
            "drafts": drafts,
            "dose_logs": dose_logs,
            "vitals": vitals,
            "alerts": alerts,
            "dispatches": dispatches,
            "communications": communications,
            "overdue_meds": overdue_meds,
        }

    # -----------------------------------------------------------------------
    # Authentication & User Preferences
    # -----------------------------------------------------------------------

    @application.post("/api/auth/login", response_model=AuthLoginResponse)
    def auth_login(payload: AuthLoginRequest) -> dict[str, Any]:
        now = utc_now_iso()
        token = secrets.token_urlsafe(32)
        lang_explicit = "lang" in payload.model_fields_set
        with write_transaction() as conn:
            existing = conn.execute(
                "SELECT * FROM users WHERE phone = ?",
                (payload.phone,),
            ).fetchone()
            if existing is not None:
                user_id = existing["id"]
                next_lang = payload.lang if lang_explicit else existing["lang"]
                conn.execute(
                    """
                    UPDATE users
                    SET name = ?, auth_provider = ?, lang = ?, last_login_at = ?
                    WHERE id = ?
                    """,
                    (payload.name, payload.auth_provider, next_lang, now, user_id),
                )
            else:
                user_id = new_id("usr")
                conn.execute(
                    """
                    INSERT INTO users (id, name, phone, auth_provider, lang, created_at, last_login_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        user_id,
                        payload.name,
                        payload.phone,
                        payload.auth_provider,
                        payload.lang,
                        now,
                        now,
                    ),
                )

            conn.execute(
                "INSERT INTO sessions (token, user_id, created_at) VALUES (?, ?, ?)",
                (token, user_id, now),
            )
            user_row = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
        return {"token": token, "user": _row_to_user(user_row)}

    @application.get("/api/auth/me", response_model=AuthMeResponse)
    def auth_me(authorization: Optional[str] = Header(default=None)) -> dict[str, Any]:
        token = _extract_bearer_token(authorization)
        with read_connection() as conn:
            user_row = conn.execute(
                """
                SELECT u.*
                FROM sessions s
                JOIN users u ON u.id = s.user_id
                WHERE s.token = ?
                """,
                (token,),
            ).fetchone()
        if user_row is None:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid or expired session token",
                headers={"WWW-Authenticate": "Bearer"},
            )
        return {"user": _row_to_user(user_row)}

    @application.patch("/api/auth/preferences", response_model=AuthMeResponse)
    def auth_update_preferences(
        payload: AuthPreferencesUpdate,
        authorization: Optional[str] = Header(default=None),
    ) -> dict[str, Any]:
        token = _extract_bearer_token(authorization)
        with write_transaction() as conn:
            session_row = conn.execute(
                "SELECT user_id FROM sessions WHERE token = ?",
                (token,),
            ).fetchone()
            if session_row is None:
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail="Invalid or expired session token",
                    headers={"WWW-Authenticate": "Bearer"},
                )
            user_id = session_row["user_id"]
            conn.execute(
                "UPDATE users SET lang = ? WHERE id = ?",
                (payload.lang, user_id),
            )
            user_row = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
        return {"user": _row_to_user(user_row)}

    @application.post("/api/auth/logout")
    def auth_logout(authorization: Optional[str] = Header(default=None)) -> dict[str, Any]:
        token = _extract_bearer_token(authorization)
        with write_transaction() as conn:
            cursor = conn.execute("DELETE FROM sessions WHERE token = ?", (token,))
            if cursor.rowcount == 0:
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail="Invalid or expired session token",
                    headers={"WWW-Authenticate": "Bearer"},
                )
        return {"logged_out": True}

    # -----------------------------------------------------------------------
    # Members CRUD + Doctor Card
    # -----------------------------------------------------------------------

    @application.get("/api/members", response_model=list[MemberOut])
    def list_members() -> list[dict[str, Any]]:
        with read_connection() as conn:
            rows = conn.execute("SELECT * FROM members ORDER BY created_at ASC, name ASC").fetchall()
            return [_row_to_member(r) for r in rows]

    @application.post("/api/members", response_model=MemberOut, status_code=status.HTTP_201_CREATED)
    def create_member(payload: MemberCreate) -> dict[str, Any]:
        member_id = new_id("mem")
        now = utc_now_iso()
        with write_transaction() as conn:
            conn.execute(
                """
                INSERT INTO members (
                    id, name, relation, blood_group, allergies_json, notes, color_idx,
                    phone, emergency_contact_name, emergency_contact_phone, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    member_id,
                    payload.name,
                    payload.relation,
                    payload.blood_group,
                    json.dumps(payload.allergies),
                    payload.notes,
                    payload.color_idx,
                    payload.phone,
                    payload.emergency_contact_name,
                    payload.emergency_contact_phone,
                    now,
                ),
            )
            row = conn.execute("SELECT * FROM members WHERE id = ?", (member_id,)).fetchone()
        return _row_to_member(row)

    @application.get("/api/members/{member_id}", response_model=MemberOut)
    def get_member(member_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(member_id)
        with read_connection() as conn:
            row = conn.execute("SELECT * FROM members WHERE id = ?", (safe_id,)).fetchone()
            if row is None:
                raise HTTPException(status_code=404, detail="Member not found")
            return _row_to_member(row)

    @application.put("/api/members/{member_id}", response_model=MemberOut)
    def update_member(member_id: str, payload: MemberUpdate) -> dict[str, Any]:
        safe_id = _check_id_or_400(member_id)
        with write_transaction() as conn:
            existing = conn.execute("SELECT * FROM members WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Member not found")

            updated_name = payload.name if payload.name is not None else existing["name"]
            updated_relation = payload.relation if payload.relation is not None else existing["relation"]
            updated_blood = payload.blood_group if payload.blood_group is not None else existing["blood_group"]
            updated_allergies = (
                json.dumps(payload.allergies) if payload.allergies is not None else existing["allergies_json"]
            )
            updated_notes = payload.notes if payload.notes is not None else existing["notes"]
            updated_color = payload.color_idx if payload.color_idx is not None else existing["color_idx"]
            updated_phone = payload.phone if payload.phone is not None else existing["phone"]
            updated_ice_name = (
                payload.emergency_contact_name
                if payload.emergency_contact_name is not None
                else existing["emergency_contact_name"]
            )
            updated_ice_phone = (
                payload.emergency_contact_phone
                if payload.emergency_contact_phone is not None
                else existing["emergency_contact_phone"]
            )

            conn.execute(
                """
                UPDATE members
                SET name = ?, relation = ?, blood_group = ?, allergies_json = ?, notes = ?,
                    color_idx = ?, phone = ?, emergency_contact_name = ?, emergency_contact_phone = ?
                WHERE id = ?
                """,
                (
                    updated_name,
                    updated_relation,
                    updated_blood,
                    updated_allergies,
                    updated_notes,
                    updated_color,
                    updated_phone,
                    updated_ice_name,
                    updated_ice_phone,
                    safe_id,
                ),
            )
            row = conn.execute("SELECT * FROM members WHERE id = ?", (safe_id,)).fetchone()
        return _row_to_member(row)

    @application.delete("/api/members/{member_id}")
    def delete_member(member_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(member_id)
        storage_to_delete: list[str] = []
        with write_transaction() as conn:
            existing = conn.execute("SELECT 1 FROM members WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Member not found")

            file_rows = conn.execute(
                """
                SELECT id, storage_name FROM files
                WHERE (owner_type = 'member' AND owner_id = ?)
                   OR (owner_type = 'prescription' AND owner_id IN (SELECT id FROM prescriptions WHERE member_id = ?))
                   OR (owner_type = 'summary' AND owner_id IN (SELECT id FROM summaries WHERE member_id = ?))
                   OR (owner_type = 'draft' AND owner_id IN (SELECT id FROM drafts WHERE member_id = ?))
                """,
                (safe_id, safe_id, safe_id, safe_id),
            ).fetchall()
            storage_to_delete = [r["storage_name"] for r in file_rows]
            if file_rows:
                conn.executemany("DELETE FROM files WHERE id = ?", [(r["id"],) for r in file_rows])
            conn.execute("DELETE FROM members WHERE id = ?", (safe_id,))

        safe_delete_storage_files(storage_to_delete)
        return {"deleted": True, "id": safe_id, "files_removed": len(storage_to_delete)}

    @application.get("/api/members/{member_id}/doctor-card")
    def get_doctor_card(member_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(member_id)
        today = dt.date.today()
        window_dates = [today - dt.timedelta(days=offset) for offset in range(6, -1, -1)]
        start_iso = window_dates[0].isoformat()
        end_iso = window_dates[-1].isoformat()

        with read_connection() as conn:
            member_row = conn.execute("SELECT * FROM members WHERE id = ?", (safe_id,)).fetchone()
            if member_row is None:
                raise HTTPException(status_code=404, detail="Member not found")
            member = _row_to_member(member_row)

            rx_rows = conn.execute(
                "SELECT * FROM prescriptions WHERE member_id = ? AND active = 1 ORDER BY name ASC",
                (safe_id,),
            ).fetchall()
            active_prescriptions = [_row_to_prescription(r) for r in rx_rows]

            sum_rows = conn.execute(
                "SELECT * FROM summaries WHERE member_id = ? ORDER BY date DESC, created_at DESC LIMIT 10",
                (safe_id,),
            ).fetchall()
            recent_summaries = [_row_to_summary(r) for r in sum_rows]

            active_rx_ids = [rx["id"] for rx in active_prescriptions]
            taken_by_date: dict[str, set[tuple[str, str]]] = {d.isoformat(): set() for d in window_dates}
            if active_rx_ids:
                placeholders = ",".join("?" for _ in active_rx_ids)
                dose_rows = conn.execute(
                    f"""
                    SELECT date, prescription_id, slot
                    FROM dose_logs
                    WHERE date >= ? AND date <= ? AND prescription_id IN ({placeholders})
                    """,
                    [start_iso, end_iso, *active_rx_ids],
                ).fetchall()
                active_slot_map = {rx["id"]: set(rx["slots"]) for rx in active_prescriptions}
                for d_row in dose_rows:
                    d_iso = d_row["date"]
                    rx_id_val = d_row["prescription_id"]
                    slot_val = d_row["slot"]
                    if d_iso in taken_by_date and slot_val in active_slot_map.get(rx_id_val, set()):
                        taken_by_date[d_iso].add((rx_id_val, slot_val))

        allergy_warnings: list[dict[str, Any]] = []
        for rx in active_prescriptions:
            conflicts = check_drug_allergy_conflicts(member["allergies"], rx["name"])
            for w in conflicts:
                allergy_warnings.append(
                    {
                        "prescription_id": rx["id"],
                        **w,
                    }
                )

        low_supply_meds = sorted(
            [
                {
                    "id": rx["id"],
                    "prescription_id": rx["id"],
                    "name": rx["name"],
                    "dosage": rx["dosage"],
                    "slots": rx["slots"],
                    "doctor": rx["doctor"],
                    "supply_days": rx["supply_days"],
                    "refill_threshold": rx["refill_threshold"],
                }
                for rx in active_prescriptions
                if rx["supply_days"] <= rx["refill_threshold"]
            ],
            key=lambda item: (item["supply_days"], item["name"]),
        )

        expected_per_day = sum(len(rx["slots"]) for rx in active_prescriptions)
        adherence_7d: list[dict[str, Any]] = []
        for day_obj in window_dates:
            day_iso = day_obj.isoformat()
            taken_count = len(taken_by_date[day_iso])
            pct = round((taken_count / expected_per_day) * 100.0, 1) if expected_per_day > 0 else 0.0
            adherence_7d.append(
                {
                    "date": day_iso,
                    "day": day_obj.strftime("%a"),
                    "taken": taken_count,
                    "expected": expected_per_day,
                    "adherence_pct": pct,
                }
            )

        return {
            "member": member,
            "blood_group": member["blood_group"],
            "allergies": member["allergies"],
            "active_prescriptions": active_prescriptions,
            "recent_summaries": recent_summaries,
            "allergy_warnings": allergy_warnings,
            "low_supply_meds": low_supply_meds,
            "adherence_7d": adherence_7d,
            "generated_at": utc_now_iso(),
        }

    # -----------------------------------------------------------------------
    # Prescriptions CRUD + Status Toggle
    # -----------------------------------------------------------------------

    @application.get("/api/prescriptions", response_model=list[PrescriptionOut])
    def list_prescriptions(
        member_id: Optional[str] = Query(default=None),
        active: Optional[bool] = Query(default=None),
    ) -> list[dict[str, Any]]:
        clauses: list[str] = []
        params: list[Any] = []
        if member_id is not None:
            clauses.append("member_id = ?")
            params.append(_check_id_or_400(member_id))
        if active is not None:
            clauses.append("active = ?")
            params.append(1 if active else 0)

        sql = "SELECT * FROM prescriptions"
        if clauses:
            sql += " WHERE " + " AND ".join(clauses)
        sql += " ORDER BY created_at ASC, name ASC"

        with read_connection() as conn:
            files_map = _group_files_by_owner(conn)
            rows = conn.execute(sql, params).fetchall()
            return [_row_to_prescription(r, files_map.get(("prescription", r["id"]), [])) for r in rows]

    @application.post("/api/prescriptions", response_model=PrescriptionOut, status_code=status.HTTP_201_CREATED)
    def create_prescription(payload: PrescriptionCreate) -> dict[str, Any]:
        rx_id = new_id("rx")
        now = utc_now_iso()
        with write_transaction() as conn:
            _ensure_member_exists(conn, payload.member_id, not_found_status=404)
            conn.execute(
                """
                INSERT INTO prescriptions (
                    id, member_id, name, dosage, slots_json, meal_rule, doctor, notes,
                    active, supply_days, refill_threshold, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    rx_id,
                    payload.member_id,
                    payload.name,
                    payload.dosage,
                    json.dumps(payload.slots),
                    payload.meal_rule,
                    payload.doctor,
                    payload.notes,
                    1 if payload.active else 0,
                    payload.supply_days,
                    payload.refill_threshold,
                    now,
                ),
            )
            row = conn.execute("SELECT * FROM prescriptions WHERE id = ?", (rx_id,)).fetchone()
        return _row_to_prescription(row, [])

    @application.get("/api/prescriptions/{rx_id}", response_model=PrescriptionOut)
    def get_prescription(rx_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(rx_id)
        with read_connection() as conn:
            row = conn.execute("SELECT * FROM prescriptions WHERE id = ?", (safe_id,)).fetchone()
            if row is None:
                raise HTTPException(status_code=404, detail="Prescription not found")
            files = _get_files_for_owner(conn, "prescription", safe_id)
            return _row_to_prescription(row, files)

    @application.put("/api/prescriptions/{rx_id}", response_model=PrescriptionOut)
    def update_prescription(rx_id: str, payload: PrescriptionUpdate) -> dict[str, Any]:
        safe_id = _check_id_or_400(rx_id)
        with write_transaction() as conn:
            existing = conn.execute("SELECT * FROM prescriptions WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Prescription not found")

            new_member_id = payload.member_id if payload.member_id is not None else existing["member_id"]
            if new_member_id != existing["member_id"]:
                _ensure_member_exists(conn, new_member_id, not_found_status=404)

            existing_supply = existing["supply_days"] if existing["supply_days"] is not None else 30
            existing_threshold = (
                existing["refill_threshold"] if existing["refill_threshold"] is not None else 7
            )

            conn.execute(
                """
                UPDATE prescriptions
                SET member_id = ?, name = ?, dosage = ?, slots_json = ?, meal_rule = ?,
                    doctor = ?, notes = ?, active = ?, supply_days = ?, refill_threshold = ?
                WHERE id = ?
                """,
                (
                    new_member_id,
                    payload.name if payload.name is not None else existing["name"],
                    payload.dosage if payload.dosage is not None else existing["dosage"],
                    json.dumps(payload.slots) if payload.slots is not None else existing["slots_json"],
                    payload.meal_rule if payload.meal_rule is not None else existing["meal_rule"],
                    payload.doctor if payload.doctor is not None else existing["doctor"],
                    payload.notes if payload.notes is not None else existing["notes"],
                    (1 if payload.active else 0) if payload.active is not None else existing["active"],
                    payload.supply_days if payload.supply_days is not None else existing_supply,
                    payload.refill_threshold if payload.refill_threshold is not None else existing_threshold,
                    safe_id,
                ),
            )
            row = conn.execute("SELECT * FROM prescriptions WHERE id = ?", (safe_id,)).fetchone()
            files = _get_files_for_owner(conn, "prescription", safe_id)
        return _row_to_prescription(row, files)

    @application.patch("/api/prescriptions/{rx_id}/status", response_model=PrescriptionOut)
    def patch_prescription_status(rx_id: str, payload: PrescriptionStatusUpdate) -> dict[str, Any]:
        safe_id = _check_id_or_400(rx_id)
        with write_transaction() as conn:
            existing = conn.execute("SELECT 1 FROM prescriptions WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Prescription not found")
            conn.execute(
                "UPDATE prescriptions SET active = ? WHERE id = ?",
                (1 if payload.active else 0, safe_id),
            )
            row = conn.execute("SELECT * FROM prescriptions WHERE id = ?", (safe_id,)).fetchone()
            files = _get_files_for_owner(conn, "prescription", safe_id)
        return _row_to_prescription(row, files)

    @application.post("/api/prescriptions/{prescription_id}/refill", response_model=PrescriptionOut)
    def refill_prescription(
        prescription_id: str,
        payload: Optional[RefillRequest] = Body(default=None),
    ) -> dict[str, Any]:
        safe_id = _check_id_or_400(prescription_id)
        add_days = payload.add_days if payload is not None else 30
        with write_transaction() as conn:
            existing = conn.execute("SELECT * FROM prescriptions WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Prescription not found")
            current_supply = existing["supply_days"] if existing["supply_days"] is not None else 30
            next_supply = min(365, int(current_supply) + add_days)
            conn.execute(
                "UPDATE prescriptions SET supply_days = ? WHERE id = ?",
                (next_supply, safe_id),
            )
            row = conn.execute("SELECT * FROM prescriptions WHERE id = ?", (safe_id,)).fetchone()
            files = _get_files_for_owner(conn, "prescription", safe_id)
        return _row_to_prescription(row, files)

    @application.post("/api/clinical/allergy-check", response_model=AllergyCheckResponse)
    def clinical_allergy_check(payload: AllergyCheckRequest) -> dict[str, Any]:
        with read_connection() as conn:
            member_row = conn.execute(
                "SELECT * FROM members WHERE id = ?",
                (payload.member_id,),
            ).fetchone()
            if member_row is None:
                raise HTTPException(status_code=404, detail=f"Member '{payload.member_id}' not found")
            member = _row_to_member(member_row)

        warnings = check_drug_allergy_conflicts(member["allergies"], payload.medicine_name)
        return {
            "member_id": member["id"],
            "medicine_name": payload.medicine_name,
            "safe": len(warnings) == 0,
            "warnings": warnings,
        }

    @application.delete("/api/prescriptions/{rx_id}")
    def delete_prescription(rx_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(rx_id)
        storage_to_delete: list[str] = []
        with write_transaction() as conn:
            existing = conn.execute("SELECT 1 FROM prescriptions WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Prescription not found")
            file_rows = conn.execute(
                "SELECT id, storage_name FROM files WHERE owner_type = 'prescription' AND owner_id = ?",
                (safe_id,),
            ).fetchall()
            storage_to_delete = [r["storage_name"] for r in file_rows]
            if file_rows:
                conn.executemany("DELETE FROM files WHERE id = ?", [(r["id"],) for r in file_rows])
            conn.execute("DELETE FROM prescriptions WHERE id = ?", (safe_id,))

        safe_delete_storage_files(storage_to_delete)
        return {"deleted": True, "id": safe_id, "files_removed": len(storage_to_delete)}

    # -----------------------------------------------------------------------
    # Daily Dose Logs
    # -----------------------------------------------------------------------

    @application.post("/api/doses/toggle", response_model=DoseToggleResponse)
    def toggle_dose(payload: DoseToggleRequest) -> dict[str, Any]:
        with write_transaction() as conn:
            rx = conn.execute("SELECT 1 FROM prescriptions WHERE id = ?", (payload.prescription_id,)).fetchone()
            if rx is None:
                raise HTTPException(status_code=404, detail="Prescription not found")

            existing = conn.execute(
                "SELECT taken_at FROM dose_logs WHERE date = ? AND prescription_id = ? AND slot = ?",
                (payload.date, payload.prescription_id, payload.slot),
            ).fetchone()

            if payload.taken is None:
                want_taken = existing is None
            else:
                want_taken = payload.taken

            if want_taken:
                taken_at = existing["taken_at"] if existing is not None else utc_now_iso()
                conn.execute(
                    """
                    INSERT OR IGNORE INTO dose_logs (date, prescription_id, slot, taken_at)
                    VALUES (?, ?, ?, ?)
                    """,
                    (payload.date, payload.prescription_id, payload.slot, taken_at),
                )
                return {
                    "date": payload.date,
                    "prescription_id": payload.prescription_id,
                    "slot": payload.slot,
                    "taken": True,
                    "taken_at": taken_at,
                }
            else:
                conn.execute(
                    "DELETE FROM dose_logs WHERE date = ? AND prescription_id = ? AND slot = ?",
                    (payload.date, payload.prescription_id, payload.slot),
                )
                return {
                    "date": payload.date,
                    "prescription_id": payload.prescription_id,
                    "slot": payload.slot,
                    "taken": False,
                    "taken_at": None,
                }

    @application.get("/api/doses/{date_str}")
    def get_doses_for_date(date_str: str) -> dict[str, Any]:
        try:
            valid_date = validate_iso_date(date_str)
        except ValueError as exc:
            raise HTTPException(status_code=422, detail=str(exc)) from exc
        with read_connection() as conn:
            rows = conn.execute(
                "SELECT * FROM dose_logs WHERE date = ? ORDER BY taken_at ASC",
                (valid_date,),
            ).fetchall()
            logs = [_row_to_dose_log(r) for r in rows]
        return {"date": valid_date, "logs": logs}

    # -----------------------------------------------------------------------
    # Medical Summaries CRUD
    # -----------------------------------------------------------------------

    @application.get("/api/summaries", response_model=list[SummaryOut])
    def list_summaries(
        member_id: Optional[str] = Query(default=None),
        category: Optional[str] = Query(default=None),
    ) -> list[dict[str, Any]]:
        clauses: list[str] = []
        params: list[Any] = []
        if member_id is not None:
            clauses.append("member_id = ?")
            params.append(_check_id_or_400(member_id))
        if category is not None and category.strip():
            clauses.append("category = ?")
            params.append(category.strip())

        sql = "SELECT * FROM summaries"
        if clauses:
            sql += " WHERE " + " AND ".join(clauses)
        sql += " ORDER BY date DESC, created_at DESC"

        with read_connection() as conn:
            files_map = _group_files_by_owner(conn)
            rows = conn.execute(sql, params).fetchall()
            return [_row_to_summary(r, files_map.get(("summary", r["id"]), [])) for r in rows]

    @application.post("/api/summaries", response_model=SummaryOut, status_code=status.HTTP_201_CREATED)
    def create_summary(payload: SummaryCreate) -> dict[str, Any]:
        summary_id = new_id("sum")
        now = utc_now_iso()
        with write_transaction() as conn:
            _ensure_member_exists(conn, payload.member_id, not_found_status=404)
            conn.execute(
                """
                INSERT INTO summaries (id, member_id, title, category, date, provider, notes, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    summary_id,
                    payload.member_id,
                    payload.title,
                    payload.category,
                    payload.date,
                    payload.provider,
                    payload.notes,
                    now,
                ),
            )
            row = conn.execute("SELECT * FROM summaries WHERE id = ?", (summary_id,)).fetchone()
        return _row_to_summary(row, [])

    @application.get("/api/summaries/{summary_id}", response_model=SummaryOut)
    def get_summary(summary_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(summary_id)
        with read_connection() as conn:
            row = conn.execute("SELECT * FROM summaries WHERE id = ?", (safe_id,)).fetchone()
            if row is None:
                raise HTTPException(status_code=404, detail="Summary not found")
            files = _get_files_for_owner(conn, "summary", safe_id)
            return _row_to_summary(row, files)

    @application.put("/api/summaries/{summary_id}", response_model=SummaryOut)
    def update_summary(summary_id: str, payload: SummaryUpdate) -> dict[str, Any]:
        safe_id = _check_id_or_400(summary_id)
        with write_transaction() as conn:
            existing = conn.execute("SELECT * FROM summaries WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Summary not found")

            new_member_id = payload.member_id if payload.member_id is not None else existing["member_id"]
            if new_member_id != existing["member_id"]:
                _ensure_member_exists(conn, new_member_id, not_found_status=404)

            conn.execute(
                """
                UPDATE summaries
                SET member_id = ?, title = ?, category = ?, date = ?, provider = ?, notes = ?
                WHERE id = ?
                """,
                (
                    new_member_id,
                    payload.title if payload.title is not None else existing["title"],
                    payload.category if payload.category is not None else existing["category"],
                    payload.date if payload.date is not None else existing["date"],
                    payload.provider if payload.provider is not None else existing["provider"],
                    payload.notes if payload.notes is not None else existing["notes"],
                    safe_id,
                ),
            )
            row = conn.execute("SELECT * FROM summaries WHERE id = ?", (safe_id,)).fetchone()
            files = _get_files_for_owner(conn, "summary", safe_id)
        return _row_to_summary(row, files)

    @application.delete("/api/summaries/{summary_id}")
    def delete_summary(summary_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(summary_id)
        storage_to_delete: list[str] = []
        with write_transaction() as conn:
            existing = conn.execute("SELECT 1 FROM summaries WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Summary not found")
            file_rows = conn.execute(
                "SELECT id, storage_name FROM files WHERE owner_type = 'summary' AND owner_id = ?",
                (safe_id,),
            ).fetchall()
            storage_to_delete = [r["storage_name"] for r in file_rows]
            if file_rows:
                conn.executemany("DELETE FROM files WHERE id = ?", [(r["id"],) for r in file_rows])
            conn.execute("DELETE FROM summaries WHERE id = ?", (safe_id,))

        safe_delete_storage_files(storage_to_delete)
        return {"deleted": True, "id": safe_id, "files_removed": len(storage_to_delete)}

    # -----------------------------------------------------------------------
    # Secure File Attachments
    # -----------------------------------------------------------------------

    @application.post("/api/files", response_model=FileOut, status_code=status.HTTP_201_CREATED)
    async def upload_file(
        file: UploadFile = File(...),
        owner_type: str = Form(...),
        owner_id: str = Form(...),
    ) -> dict[str, Any]:
        owner_type_clean = owner_type.strip().lower()
        if owner_type_clean not in OWNER_TABLE_MAP:
            raise HTTPException(
                status_code=422,
                detail=f"Invalid owner_type '{owner_type}'. Must be one of {sorted(OWNER_TABLE_MAP)}",
            )
        safe_owner_id = _check_id_or_400(owner_id.strip())

        mime_type = _normalize_mime(file.content_type)
        if mime_type not in ALLOWED_MIME_TO_EXT:
            raise HTTPException(
                status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
                detail=f"Unsupported media type '{mime_type or 'unknown'}'",
            )

        # Verify owner record exists before persisting blob
        owner_table = OWNER_TABLE_MAP[owner_type_clean]
        with read_connection() as conn:
            owner_row = conn.execute(
                f"SELECT 1 FROM {owner_table} WHERE id = ?",
                (safe_owner_id,),
            ).fetchone()
            if owner_row is None:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail=f"Owner {owner_type_clean} '{safe_owner_id}' not found",
                )

        uploads_dir = get_uploads_dir()
        uploads_dir.mkdir(parents=True, exist_ok=True)
        storage_name = f"{uuid.uuid4().hex}{ALLOWED_MIME_TO_EXT[mime_type]}"
        dest_path = safe_resolve_upload_path(storage_name, uploads_dir)

        total_bytes = 0
        try:
            with dest_path.open("wb") as out_fp:
                while True:
                    chunk = await file.read(UPLOAD_CHUNK_SIZE)
                    if not chunk:
                        break
                    total_bytes += len(chunk)
                    if total_bytes > MAX_UPLOAD_BYTES:
                        raise HTTPException(
                            status_code=413,
                            detail=f"File exceeds maximum allowed size of {MAX_UPLOAD_BYTES} bytes (15 MB)",
                        )
                    out_fp.write(chunk)
        except HTTPException:
            if dest_path.exists():
                dest_path.unlink(missing_ok=True)
            raise
        except Exception:
            if dest_path.exists():
                dest_path.unlink(missing_ok=True)
            raise
        finally:
            await file.close()

        if total_bytes == 0:
            dest_path.unlink(missing_ok=True)
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Uploaded file is empty",
            )

        file_id = new_id("fil")
        display_name = _sanitize_display_filename(file.filename)
        now = utc_now_iso()

        try:
            with write_transaction() as conn:
                # Re-verify owner inside write lock to avoid race with concurrent delete
                still_exists = conn.execute(
                    f"SELECT 1 FROM {owner_table} WHERE id = ?",
                    (safe_owner_id,),
                ).fetchone()
                if still_exists is None:
                    raise HTTPException(
                        status_code=status.HTTP_404_NOT_FOUND,
                        detail=f"Owner {owner_type_clean} '{safe_owner_id}' not found",
                    )
                conn.execute(
                    """
                    INSERT INTO files (id, owner_type, owner_id, name, mime_type, size_bytes, storage_name, uploaded_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        file_id,
                        owner_type_clean,
                        safe_owner_id,
                        display_name,
                        mime_type,
                        total_bytes,
                        storage_name,
                        now,
                    ),
                )
                row = conn.execute("SELECT * FROM files WHERE id = ?", (file_id,)).fetchone()
        except Exception:
            dest_path.unlink(missing_ok=True)
            raise

        return _row_to_file(row)

    @application.get("/api/files/{file_id}")
    def download_file(file_id: str) -> FileResponse:
        safe_id = _check_id_or_400(file_id)
        with read_connection() as conn:
            row = conn.execute("SELECT * FROM files WHERE id = ?", (safe_id,)).fetchone()
            if row is None:
                raise HTTPException(status_code=404, detail="File not found")

        try:
            disk_path = safe_resolve_upload_path(row["storage_name"])
        except ValueError as exc:
            raise HTTPException(status_code=400, detail="Invalid file reference") from exc

        if not disk_path.is_file():
            raise HTTPException(status_code=404, detail="Stored file content not found")

        return FileResponse(
            path=str(disk_path),
            media_type=row["mime_type"],
            filename=row["name"],
        )

    @application.delete("/api/files/{file_id}")
    def delete_file(file_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(file_id)
        storage_name: Optional[str] = None
        with write_transaction() as conn:
            row = conn.execute("SELECT storage_name FROM files WHERE id = ?", (safe_id,)).fetchone()
            if row is None:
                raise HTTPException(status_code=404, detail="File not found")
            storage_name = row["storage_name"]
            conn.execute("DELETE FROM files WHERE id = ?", (safe_id,))

        if storage_name:
            safe_delete_storage_files([storage_name])
        return {"deleted": True, "id": safe_id}

    # -----------------------------------------------------------------------
    # Drafts Lifecycle & Atomic Publish
    # -----------------------------------------------------------------------

    @application.get("/api/drafts", response_model=list[DraftOut])
    def list_drafts(
        kind: Optional[str] = Query(default=None),
        member_id: Optional[str] = Query(default=None),
    ) -> list[dict[str, Any]]:
        clauses: list[str] = []
        params: list[Any] = []
        if kind is not None:
            if kind not in ("prescription", "summary", "message", "sos"):
                raise HTTPException(
                    status_code=422,
                    detail="kind must be 'prescription', 'summary', 'message', or 'sos'",
                )
            clauses.append("kind = ?")
            params.append(kind)
        if member_id is not None:
            clauses.append("member_id = ?")
            params.append(_check_id_or_400(member_id))

        sql = "SELECT * FROM drafts"
        if clauses:
            sql += " WHERE " + " AND ".join(clauses)
        sql += " ORDER BY updated_at DESC"

        with read_connection() as conn:
            files_map = _group_files_by_owner(conn)
            rows = conn.execute(sql, params).fetchall()
            return [_row_to_draft(r, files_map.get(("draft", r["id"]), [])) for r in rows]

    @application.post("/api/drafts", response_model=DraftOut, status_code=status.HTTP_201_CREATED)
    def create_draft(payload: DraftCreate) -> dict[str, Any]:
        draft_id = new_id("drf")
        now = utc_now_iso()
        with write_transaction() as conn:
            if payload.member_id is not None:
                _ensure_member_exists(conn, payload.member_id, not_found_status=404)
            conn.execute(
                """
                INSERT INTO drafts (id, kind, member_id, title, payload_json, updated_at)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (
                    draft_id,
                    payload.kind,
                    payload.member_id,
                    payload.title,
                    json.dumps(payload.payload),
                    now,
                ),
            )
            row = conn.execute("SELECT * FROM drafts WHERE id = ?", (draft_id,)).fetchone()
        return _row_to_draft(row, [])

    @application.get("/api/drafts/{draft_id}", response_model=DraftOut)
    def get_draft(draft_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(draft_id)
        with read_connection() as conn:
            row = conn.execute("SELECT * FROM drafts WHERE id = ?", (safe_id,)).fetchone()
            if row is None:
                raise HTTPException(status_code=404, detail="Draft not found")
            files = _get_files_for_owner(conn, "draft", safe_id)
            return _row_to_draft(row, files)

    @application.put("/api/drafts/{draft_id}", response_model=DraftOut)
    def update_draft(draft_id: str, payload: DraftUpdate) -> dict[str, Any]:
        safe_id = _check_id_or_400(draft_id)
        now = utc_now_iso()
        fields_set = payload.model_fields_set
        with write_transaction() as conn:
            existing = conn.execute("SELECT * FROM drafts WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Draft not found")

            new_kind = payload.kind if payload.kind is not None else existing["kind"]
            if "member_id" in fields_set:
                new_member_id = payload.member_id
                if new_member_id is not None:
                    _ensure_member_exists(conn, new_member_id, not_found_status=404)
            else:
                new_member_id = existing["member_id"]

            new_title = payload.title if payload.title is not None else existing["title"]
            new_payload_json = (
                json.dumps(payload.payload) if payload.payload is not None else existing["payload_json"]
            )

            conn.execute(
                """
                UPDATE drafts
                SET kind = ?, member_id = ?, title = ?, payload_json = ?, updated_at = ?
                WHERE id = ?
                """,
                (new_kind, new_member_id, new_title, new_payload_json, now, safe_id),
            )
            row = conn.execute("SELECT * FROM drafts WHERE id = ?", (safe_id,)).fetchone()
            files = _get_files_for_owner(conn, "draft", safe_id)
        return _row_to_draft(row, files)

    @application.delete("/api/drafts/{draft_id}")
    def delete_draft(draft_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(draft_id)
        storage_to_delete: list[str] = []
        with write_transaction() as conn:
            existing = conn.execute("SELECT 1 FROM drafts WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Draft not found")
            file_rows = conn.execute(
                "SELECT id, storage_name FROM files WHERE owner_type = 'draft' AND owner_id = ?",
                (safe_id,),
            ).fetchall()
            storage_to_delete = [r["storage_name"] for r in file_rows]
            if file_rows:
                conn.executemany("DELETE FROM files WHERE id = ?", [(r["id"],) for r in file_rows])
            conn.execute("DELETE FROM drafts WHERE id = ?", (safe_id,))

        safe_delete_storage_files(storage_to_delete)
        return {"deleted": True, "id": safe_id, "files_removed": len(storage_to_delete)}

    @application.post("/api/drafts/{draft_id}/publish", response_model=DraftPublishResponse)
    def publish_draft(draft_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(draft_id)
        now = utc_now_iso()

        with write_transaction() as conn:
            draft_row = conn.execute("SELECT * FROM drafts WHERE id = ?", (safe_id,)).fetchone()
            if draft_row is None:
                raise HTTPException(status_code=404, detail="Draft not found")

            kind = draft_row["kind"]
            raw_payload = json.loads(draft_row["payload_json"] or "{}")
            if not isinstance(raw_payload, dict):
                raise HTTPException(
                    status_code=422,
                    detail="Draft payload must be a JSON object",
                )

            merged = dict(raw_payload)
            if not merged.get("member_id") and draft_row["member_id"]:
                merged["member_id"] = draft_row["member_id"]

            if kind == "prescription":
                if not merged.get("name") and draft_row["title"]:
                    merged["name"] = draft_row["title"]
                try:
                    validated_rx = PrescriptionCreate.model_validate(merged)
                except ValidationError as exc:
                    raise HTTPException(
                        status_code=422,
                        detail=json.loads(exc.json()),
                    ) from exc

                _ensure_member_exists(conn, validated_rx.member_id, not_found_status=422)

                new_rx_id = new_id("rx")
                conn.execute(
                    """
                    INSERT INTO prescriptions (
                        id, member_id, name, dosage, slots_json, meal_rule, doctor, notes,
                        active, supply_days, refill_threshold, created_at
                    )
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        new_rx_id,
                        validated_rx.member_id,
                        validated_rx.name,
                        validated_rx.dosage,
                        json.dumps(validated_rx.slots),
                        validated_rx.meal_rule,
                        validated_rx.doctor,
                        validated_rx.notes,
                        1 if validated_rx.active else 0,
                        validated_rx.supply_days,
                        validated_rx.refill_threshold,
                        now,
                    ),
                )
                conn.execute(
                    "UPDATE files SET owner_type = 'prescription', owner_id = ? WHERE owner_type = 'draft' AND owner_id = ?",
                    (new_rx_id, safe_id),
                )
                conn.execute("DELETE FROM drafts WHERE id = ?", (safe_id,))

                created_row = conn.execute("SELECT * FROM prescriptions WHERE id = ?", (new_rx_id,)).fetchone()
                transferred_files = _get_files_for_owner(conn, "prescription", new_rx_id)
                record = _row_to_prescription(created_row, transferred_files)
                return {"published_kind": "prescription", "record": record}

            elif kind == "summary":
                if not merged.get("title") and draft_row["title"]:
                    merged["title"] = draft_row["title"]
                try:
                    validated_sum = SummaryCreate.model_validate(merged)
                except ValidationError as exc:
                    raise HTTPException(
                        status_code=422,
                        detail=json.loads(exc.json()),
                    ) from exc

                _ensure_member_exists(conn, validated_sum.member_id, not_found_status=422)

                new_sum_id = new_id("sum")
                conn.execute(
                    """
                    INSERT INTO summaries (id, member_id, title, category, date, provider, notes, created_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        new_sum_id,
                        validated_sum.member_id,
                        validated_sum.title,
                        validated_sum.category,
                        validated_sum.date,
                        validated_sum.provider,
                        validated_sum.notes,
                        now,
                    ),
                )
                conn.execute(
                    "UPDATE files SET owner_type = 'summary', owner_id = ? WHERE owner_type = 'draft' AND owner_id = ?",
                    (new_sum_id, safe_id),
                )
                conn.execute("DELETE FROM drafts WHERE id = ?", (safe_id,))

                created_row = conn.execute("SELECT * FROM summaries WHERE id = ?", (new_sum_id,)).fetchone()
                transferred_files = _get_files_for_owner(conn, "summary", new_sum_id)
                record = _row_to_summary(created_row, transferred_files)
                return {"published_kind": "summary", "record": record}

            else:
                raise HTTPException(status_code=422, detail=f"Unsupported draft kind: {kind}")

    # -----------------------------------------------------------------------
    # Health Vitals CRUD & Trend Upsert
    # -----------------------------------------------------------------------

    @application.get("/api/vitals", response_model=list[VitalOut])
    def list_vitals(member_id: Optional[str] = Query(default=None)) -> list[dict[str, Any]]:
        clauses: list[str] = []
        params: list[Any] = []
        if member_id is not None:
            clauses.append("member_id = ?")
            params.append(_check_id_or_400(member_id))

        sql = "SELECT * FROM vitals"
        if clauses:
            sql += " WHERE " + " AND ".join(clauses)
        sql += " ORDER BY updated_at DESC, label ASC"

        with read_connection() as conn:
            rows = conn.execute(sql, params).fetchall()
            return [_row_to_vital(r) for r in rows]

    @application.post("/api/vitals", response_model=VitalOut, status_code=status.HTTP_201_CREATED)
    def upsert_vital(payload: VitalUpsertRequest, response: Response) -> dict[str, Any]:
        now = utc_now_iso()
        fields_set = payload.model_fields_set
        num_point = _extract_vital_numeric(payload.value)

        with write_transaction() as conn:
            _ensure_member_exists(conn, payload.member_id, not_found_status=404)

            if payload.id is not None:
                existing = conn.execute(
                    "SELECT * FROM vitals WHERE id = ?",
                    (payload.id,),
                ).fetchone()
                if existing is None:
                    raise HTTPException(status_code=404, detail="Vital not found")
            else:
                existing = conn.execute(
                    "SELECT * FROM vitals WHERE member_id = ? AND LOWER(label) = LOWER(?)",
                    (payload.member_id, payload.label),
                ).fetchone()

            if existing is not None:
                vital_id = existing["id"]
                if payload.history is not None:
                    next_history = list(payload.history)[-MAX_VITAL_HISTORY_POINTS:]
                else:
                    next_history = json.loads(existing["history_json"] or "[]")
                    if num_point is not None:
                        next_history.append(num_point)
                    next_history = next_history[-MAX_VITAL_HISTORY_POINTS:]

                next_unit = payload.unit if "unit" in fields_set else existing["unit"]
                next_status = (
                    (payload.status or "Normal") if "status" in fields_set else existing["status"]
                )
                next_tone = payload.tone if "tone" in fields_set else existing["tone"]

                conn.execute(
                    """
                    UPDATE vitals
                    SET member_id = ?, label = ?, value = ?, unit = ?, status = ?, tone = ?, history_json = ?, updated_at = ?
                    WHERE id = ?
                    """,
                    (
                        payload.member_id,
                        payload.label,
                        payload.value,
                        next_unit,
                        next_status,
                        next_tone,
                        json.dumps(next_history),
                        now,
                        vital_id,
                    ),
                )
                row = conn.execute("SELECT * FROM vitals WHERE id = ?", (vital_id,)).fetchone()
                response.status_code = status.HTTP_200_OK
                return _row_to_vital(row)

            vital_id = new_id("vit")
            if payload.history is not None:
                initial_history = list(payload.history)[-MAX_VITAL_HISTORY_POINTS:]
            else:
                initial_history = [num_point] if num_point is not None else []

            conn.execute(
                """
                INSERT INTO vitals (id, member_id, label, value, unit, status, tone, history_json, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    vital_id,
                    payload.member_id,
                    payload.label,
                    payload.value,
                    payload.unit,
                    payload.status or "Normal",
                    payload.tone,
                    json.dumps(initial_history),
                    now,
                ),
            )
            row = conn.execute("SELECT * FROM vitals WHERE id = ?", (vital_id,)).fetchone()
            response.status_code = status.HTTP_201_CREATED
            return _row_to_vital(row)

    @application.delete("/api/vitals/{vital_id}")
    def delete_vital(vital_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(vital_id)
        with write_transaction() as conn:
            cursor = conn.execute("DELETE FROM vitals WHERE id = ?", (safe_id,))
            if cursor.rowcount == 0:
                raise HTTPException(status_code=404, detail="Vital not found")
        return {"deleted": True, "id": safe_id}

    # -----------------------------------------------------------------------
    # Backup Export & Import
    # -----------------------------------------------------------------------

    @application.get("/api/backup/export")
    def export_backup() -> dict[str, Any]:
        with read_connection() as conn:
            members = [
                _row_to_member(r)
                for r in conn.execute("SELECT * FROM members ORDER BY created_at ASC").fetchall()
            ]
            prescriptions = [
                {
                    "id": r["id"],
                    "member_id": r["member_id"],
                    "name": r["name"],
                    "dosage": r["dosage"],
                    "slots": json.loads(r["slots_json"] or "[]"),
                    "meal_rule": r["meal_rule"],
                    "doctor": r["doctor"],
                    "notes": r["notes"],
                    "active": bool(r["active"]),
                    "supply_days": int(r["supply_days"]) if r["supply_days"] is not None else 30,
                    "refill_threshold": int(r["refill_threshold"]) if r["refill_threshold"] is not None else 7,
                    "created_at": r["created_at"],
                }
                for r in conn.execute("SELECT * FROM prescriptions ORDER BY created_at ASC").fetchall()
            ]
            dose_logs = [
                _row_to_dose_log(r)
                for r in conn.execute("SELECT * FROM dose_logs ORDER BY date ASC, taken_at ASC").fetchall()
            ]
            summaries = [
                {
                    "id": r["id"],
                    "member_id": r["member_id"],
                    "title": r["title"],
                    "category": r["category"],
                    "date": r["date"],
                    "provider": r["provider"],
                    "notes": r["notes"],
                    "created_at": r["created_at"],
                }
                for r in conn.execute("SELECT * FROM summaries ORDER BY date ASC, created_at ASC").fetchall()
            ]
            drafts = [
                {
                    "id": r["id"],
                    "kind": r["kind"],
                    "member_id": r["member_id"],
                    "title": r["title"],
                    "payload": json.loads(r["payload_json"] or "{}"),
                    "updated_at": r["updated_at"],
                }
                for r in conn.execute("SELECT * FROM drafts ORDER BY updated_at ASC").fetchall()
            ]
            vitals = [
                _row_to_vital(r)
                for r in conn.execute("SELECT * FROM vitals ORDER BY updated_at ASC, label ASC").fetchall()
            ]

            file_rows = conn.execute("SELECT * FROM files ORDER BY uploaded_at ASC").fetchall()
            files_out: list[dict[str, Any]] = []
            for r in file_rows:
                content_b64: Optional[str] = None
                try:
                    path = safe_resolve_upload_path(r["storage_name"])
                    if path.is_file():
                        content_b64 = base64.b64encode(path.read_bytes()).decode("ascii")
                except (ValueError, OSError):
                    content_b64 = None
                files_out.append(
                    {
                        "id": r["id"],
                        "owner_type": r["owner_type"],
                        "owner_id": r["owner_id"],
                        "name": r["name"],
                        "mime_type": r["mime_type"],
                        "size_bytes": r["size_bytes"],
                        "uploaded_at": r["uploaded_at"],
                        "content_b64": content_b64,
                    }
                )

        return {
            "version": 1,
            "exported_at": utc_now_iso(),
            "members": members,
            "prescriptions": prescriptions,
            "dose_logs": dose_logs,
            "summaries": summaries,
            "drafts": drafts,
            "vitals": vitals,
            "files": files_out,
        }

    @application.post("/api/backup/import")
    def import_backup(payload: BackupPayload) -> dict[str, Any]:
        uploads_dir = get_uploads_dir()
        uploads_dir.mkdir(parents=True, exist_ok=True)

        # Stage restored files safely before mutating database
        staged_files: list[tuple[Any, str, int]] = []
        newly_written_storage: list[str] = []
        try:
            for f_entry in payload.files:
                mime = _normalize_mime(f_entry.mime_type)
                if mime not in ALLOWED_MIME_TO_EXT:
                    raise HTTPException(
                        status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
                        detail=f"Unsupported media type in backup: '{mime}'",
                    )
                if f_entry.content_b64 is not None:
                    try:
                        raw_bytes = base64.b64decode(f_entry.content_b64, validate=True)
                    except (binascii.Error, ValueError) as exc:
                        raise HTTPException(status_code=422, detail=f"Invalid base64 for file '{f_entry.id}'") from exc
                    if len(raw_bytes) > MAX_UPLOAD_BYTES:
                        raise HTTPException(status_code=413, detail=f"Backup file '{f_entry.id}' exceeds 15 MB")
                    storage_name = f"{uuid.uuid4().hex}{ALLOWED_MIME_TO_EXT[mime]}"
                    dest = safe_resolve_upload_path(storage_name, uploads_dir)
                    dest.write_bytes(raw_bytes)
                    newly_written_storage.append(storage_name)
                    staged_files.append((f_entry, storage_name, len(raw_bytes)))
                else:
                    storage_name = f"{uuid.uuid4().hex}{ALLOWED_MIME_TO_EXT[mime]}"
                    staged_files.append((f_entry, storage_name, f_entry.size_bytes))

            old_storage_names: list[str] = []
            with write_transaction() as conn:
                old_rows = conn.execute("SELECT storage_name FROM files").fetchall()
                old_storage_names = [r["storage_name"] for r in old_rows]

                conn.execute("DELETE FROM files")
                conn.execute("DELETE FROM vitals")
                conn.execute("DELETE FROM dose_logs")
                conn.execute("DELETE FROM drafts")
                conn.execute("DELETE FROM summaries")
                conn.execute("DELETE FROM prescriptions")
                conn.execute("DELETE FROM members")

                conn.executemany(
                    """
                    INSERT INTO members (
                        id, name, relation, blood_group, allergies_json, notes, color_idx,
                        phone, emergency_contact_name, emergency_contact_phone, created_at
                    )
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    [
                        (
                            _check_id_or_400(m.id),
                            m.name,
                            m.relation,
                            m.blood_group,
                            json.dumps(m.allergies),
                            m.notes,
                            m.color_idx,
                            m.phone,
                            m.emergency_contact_name,
                            m.emergency_contact_phone,
                            m.created_at,
                        )
                        for m in payload.members
                    ],
                )

                conn.executemany(
                    """
                    INSERT INTO prescriptions (
                        id, member_id, name, dosage, slots_json, meal_rule, doctor, notes,
                        active, supply_days, refill_threshold, created_at
                    )
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    [
                        (
                            _check_id_or_400(rx.id),
                            rx.member_id,
                            rx.name,
                            rx.dosage,
                            json.dumps(rx.slots),
                            rx.meal_rule,
                            rx.doctor,
                            rx.notes,
                            1 if rx.active else 0,
                            rx.supply_days,
                            rx.refill_threshold,
                            rx.created_at,
                        )
                        for rx in payload.prescriptions
                    ],
                )

                conn.executemany(
                    """
                    INSERT INTO dose_logs (date, prescription_id, slot, taken_at)
                    VALUES (?, ?, ?, ?)
                    """,
                    [(d.date, d.prescription_id, d.slot, d.taken_at) for d in payload.dose_logs],
                )

                conn.executemany(
                    """
                    INSERT INTO summaries (id, member_id, title, category, date, provider, notes, created_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    [
                        (
                            _check_id_or_400(s.id),
                            s.member_id,
                            s.title,
                            s.category,
                            s.date,
                            s.provider,
                            s.notes,
                            s.created_at,
                        )
                        for s in payload.summaries
                    ],
                )

                conn.executemany(
                    """
                    INSERT INTO drafts (id, kind, member_id, title, payload_json, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                    [
                        (
                            _check_id_or_400(d.id),
                            d.kind,
                            d.member_id,
                            d.title,
                            json.dumps(d.payload),
                            d.updated_at,
                        )
                        for d in payload.drafts
                    ],
                )

                conn.executemany(
                    """
                    INSERT INTO vitals (id, member_id, label, value, unit, status, tone, history_json, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    [
                        (
                            _check_id_or_400(v.id),
                            v.member_id,
                            v.label,
                            v.value,
                            v.unit,
                            v.status,
                            v.tone,
                            json.dumps(v.history),
                            v.updated_at,
                        )
                        for v in payload.vitals
                    ],
                )

                conn.executemany(
                    """
                    INSERT INTO files (id, owner_type, owner_id, name, mime_type, size_bytes, storage_name, uploaded_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    [
                        (
                            _check_id_or_400(f_entry.id),
                            f_entry.owner_type,
                            _check_id_or_400(f_entry.owner_id),
                            _sanitize_display_filename(f_entry.name),
                            _normalize_mime(f_entry.mime_type),
                            actual_size,
                            storage_name,
                            f_entry.uploaded_at,
                        )
                        for (f_entry, storage_name, actual_size) in staged_files
                    ],
                )

                conn.execute("INSERT OR REPLACE INTO _meta (key, value) VALUES ('seeded', '1')")
        except sqlite3.IntegrityError as exc:
            safe_delete_storage_files(newly_written_storage, uploads_dir)
            raise HTTPException(
                status_code=422,
                detail=f"Backup referential integrity error: {exc}",
            ) from exc
        except Exception:
            safe_delete_storage_files(newly_written_storage, uploads_dir)
            raise

        safe_delete_storage_files(old_storage_names, uploads_dir)
        return {
            "status": "ok",
            "counts": {
                "members": len(payload.members),
                "prescriptions": len(payload.prescriptions),
                "dose_logs": len(payload.dose_logs),
                "summaries": len(payload.summaries),
                "drafts": len(payload.drafts),
                "vitals": len(payload.vitals),
                "files": len(staged_files),
            },
        }

    # -----------------------------------------------------------------------
    # Nepal Emergency Directory, Blood Intelligence & Ambulance GPS Sync
    # -----------------------------------------------------------------------

    @application.get("/api/emergency/nepal")
    def get_nepal_emergency_directory() -> dict[str, Any]:
        return NEPAL_EMERGENCY_DIRECTORY

    @application.get("/api/emergency/dispatches", response_model=list[AmbulanceDispatchOut])
    def list_ambulance_dispatches(
        member_id: Optional[str] = Query(default=None),
        status_filter: Optional[str] = Query(default=None, alias="status"),
        limit: int = Query(default=50, ge=1, le=200),
    ) -> list[dict[str, Any]]:
        clauses: list[str] = []
        params: list[Any] = []
        if member_id is not None:
            clauses.append("member_id = ?")
            params.append(_check_id_or_400(member_id))
        if status_filter is not None:
            if status_filter not in ("locating", "dispatched", "en_route", "arrived", "cancelled"):
                raise HTTPException(status_code=422, detail="Invalid dispatch status filter")
            clauses.append("status = ?")
            params.append(status_filter)

        sql = "SELECT * FROM ambulance_dispatches"
        if clauses:
            sql += " WHERE " + " AND ".join(clauses)
        sql += " ORDER BY created_at DESC, rowid DESC LIMIT ?"
        params.append(limit)

        with read_connection() as conn:
            rows = conn.execute(sql, params).fetchall()
            return [_row_to_dispatch(r) for r in rows]

    @application.post(
        "/api/emergency/ambulance-sync",
        response_model=AmbulanceDispatchOut,
        status_code=status.HTTP_201_CREATED,
    )
    def sync_ambulance_location(payload: AmbulanceSyncCreate) -> dict[str, Any]:
        dispatch_id = new_id("amb")
        alert_id = new_id("alt")
        now = utc_now_iso()
        maps_url = f"https://maps.google.com/?q={payload.latitude},{payload.longitude}"
        draft_id: Optional[str] = None

        with write_transaction() as conn:
            member: Optional[dict[str, Any]] = None
            member_name = ""
            blood_group = ""
            if payload.member_id is not None:
                m_row = conn.execute(
                    "SELECT * FROM members WHERE id = ?",
                    (payload.member_id,),
                ).fetchone()
                if m_row is None:
                    raise HTTPException(
                        status_code=404,
                        detail=f"Member '{payload.member_id}' not found",
                    )
                member = _row_to_member(m_row)
                member_name = member["name"]
                blood_group = member["blood_group"]

            conn.execute(
                """
                INSERT INTO ambulance_dispatches (
                    id, member_id, member_name, blood_group, ambulance_number,
                    latitude, longitude, accuracy_m, landmark, maps_url,
                    status, eta_minutes, notes, created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    dispatch_id,
                    payload.member_id,
                    member_name,
                    blood_group,
                    payload.ambulance_number,
                    payload.latitude,
                    payload.longitude,
                    payload.accuracy_m,
                    payload.landmark,
                    maps_url,
                    "dispatched",
                    payload.eta_minutes,
                    payload.notes,
                    now,
                    now,
                ),
            )

            who_label = member_name or "Emergency Patient"
            bg_label = f" ({blood_group})" if blood_group else ""
            landmark_part = f" near {payload.landmark}" if payload.landmark else ""
            alert_title = f"Ambulance {payload.ambulance_number} Dispatched — {who_label}{bg_label}"
            alert_message = (
                f"Live GPS synced{landmark_part}. ETA: ~{payload.eta_minutes} mins. "
                f"Map: {maps_url}"
            )
            conn.execute(
                """
                INSERT INTO alerts (
                    id, member_id, category, severity, title, message,
                    action_type, action_payload_json, is_read, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    alert_id,
                    payload.member_id,
                    "ambulance",
                    "critical",
                    alert_title,
                    alert_message,
                    "open_dispatch",
                    json.dumps(
                        {
                            "dispatch_id": dispatch_id,
                            "maps_url": maps_url,
                            "ambulance_number": payload.ambulance_number,
                            "eta_minutes": payload.eta_minutes,
                        }
                    ),
                    0,
                    now,
                ),
            )

            if payload.create_sos_draft:
                draft_id = new_id("drf")
                draft_member = member or {
                    "id": None,
                    "name": who_label,
                    "blood_group": blood_group,
                    "allergies": [],
                    "phone": "",
                    "emergency_contact_phone": "",
                }
                composed = _compose_auto_draft(
                    member=draft_member,
                    kind="sos",
                    tone="sos",
                    lang=payload.lang,
                    landmark=payload.landmark,
                    latitude=payload.latitude,
                    longitude=payload.longitude,
                )
                conn.execute(
                    """
                    INSERT INTO drafts (id, kind, member_id, title, payload_json, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                    (
                        draft_id,
                        "sos",
                        payload.member_id,
                        composed["subject"],
                        json.dumps(
                            {
                                "kind": "sos",
                                "dispatch_id": dispatch_id,
                                **composed,
                            }
                        ),
                        now,
                    ),
                )

            row = conn.execute(
                "SELECT * FROM ambulance_dispatches WHERE id = ?",
                (dispatch_id,),
            ).fetchone()

        return _row_to_dispatch(row, alert_id=alert_id, draft_id=draft_id)

    @application.patch("/api/emergency/dispatches/{dispatch_id}", response_model=AmbulanceDispatchOut)
    def update_ambulance_dispatch(
        dispatch_id: str,
        payload: AmbulanceStatusUpdate,
    ) -> dict[str, Any]:
        safe_id = _check_id_or_400(dispatch_id)
        now = utc_now_iso()
        with write_transaction() as conn:
            existing = conn.execute(
                "SELECT * FROM ambulance_dispatches WHERE id = ?",
                (safe_id,),
            ).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Ambulance dispatch not found")

            next_eta = payload.eta_minutes if payload.eta_minutes is not None else existing["eta_minutes"]
            next_notes = payload.notes if payload.notes is not None else existing["notes"]
            next_landmark = payload.landmark if payload.landmark is not None else existing["landmark"]
            conn.execute(
                """
                UPDATE ambulance_dispatches
                SET status = ?, eta_minutes = ?, notes = ?, landmark = ?, updated_at = ?
                WHERE id = ?
                """,
                (payload.status, next_eta, next_notes, next_landmark, now, safe_id),
            )
            row = conn.execute(
                "SELECT * FROM ambulance_dispatches WHERE id = ?",
                (safe_id,),
            ).fetchone()
        return _row_to_dispatch(row)

    # -----------------------------------------------------------------------
    # Alert Notifications
    # -----------------------------------------------------------------------

    @application.get("/api/alerts", response_model=list[AlertOut])
    def list_alerts(
        member_id: Optional[str] = Query(default=None),
        unread_only: bool = Query(default=False),
        category: Optional[str] = Query(default=None),
        severity: Optional[str] = Query(default=None),
    ) -> list[dict[str, Any]]:
        clauses: list[str] = []
        params: list[Any] = []
        if member_id is not None:
            clauses.append("member_id = ?")
            params.append(_check_id_or_400(member_id))
        if unread_only:
            clauses.append("is_read = 0")
        if category is not None:
            if category not in ("sos", "missed_dose", "ambulance", "blood", "refill", "system"):
                raise HTTPException(status_code=422, detail="Invalid alert category")
            clauses.append("category = ?")
            params.append(category)
        if severity is not None:
            if severity not in ("critical", "high", "medium", "info"):
                raise HTTPException(status_code=422, detail="Invalid alert severity")
            clauses.append("severity = ?")
            params.append(severity)

        sql = "SELECT * FROM alerts"
        if clauses:
            sql += " WHERE " + " AND ".join(clauses)
        sql += " ORDER BY created_at DESC, rowid DESC"

        with read_connection() as conn:
            rows = conn.execute(sql, params).fetchall()
            return [_row_to_alert(r) for r in rows]

    @application.post("/api/alerts", response_model=AlertOut, status_code=status.HTTP_201_CREATED)
    def create_alert(payload: AlertCreate) -> dict[str, Any]:
        alert_id = new_id("alt")
        now = utc_now_iso()
        with write_transaction() as conn:
            if payload.member_id is not None:
                _ensure_member_exists(conn, payload.member_id, not_found_status=404)
            conn.execute(
                """
                INSERT INTO alerts (
                    id, member_id, category, severity, title, message,
                    action_type, action_payload_json, is_read, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    alert_id,
                    payload.member_id,
                    payload.category,
                    payload.severity,
                    payload.title,
                    payload.message,
                    payload.action_type,
                    json.dumps(payload.action_payload),
                    0,
                    now,
                ),
            )
            row = conn.execute("SELECT * FROM alerts WHERE id = ?", (alert_id,)).fetchone()
        return _row_to_alert(row)

    @application.patch("/api/alerts/{alert_id}/read", response_model=AlertOut)
    def mark_alert_read(
        alert_id: str,
        payload: Optional[dict[str, bool]] = Body(default=None),
    ) -> dict[str, Any]:
        safe_id = _check_id_or_400(alert_id)
        is_read_val = True if payload is None else bool(payload.get("is_read", True))
        with write_transaction() as conn:
            existing = conn.execute("SELECT 1 FROM alerts WHERE id = ?", (safe_id,)).fetchone()
            if existing is None:
                raise HTTPException(status_code=404, detail="Alert not found")
            conn.execute(
                "UPDATE alerts SET is_read = ? WHERE id = ?",
                (1 if is_read_val else 0, safe_id),
            )
            row = conn.execute("SELECT * FROM alerts WHERE id = ?", (safe_id,)).fetchone()
        return _row_to_alert(row)

    @application.post("/api/alerts/read-all")
    def mark_all_alerts_read(member_id: Optional[str] = Query(default=None)) -> dict[str, Any]:
        with write_transaction() as conn:
            if member_id is not None:
                safe_member_id = _check_id_or_400(member_id)
                cursor = conn.execute(
                    "UPDATE alerts SET is_read = 1 WHERE is_read = 0 AND member_id = ?",
                    (safe_member_id,),
                )
            else:
                cursor = conn.execute("UPDATE alerts SET is_read = 1 WHERE is_read = 0")
            updated = cursor.rowcount
        return {"updated": updated, "all_read": True}

    @application.delete("/api/alerts/{alert_id}")
    def delete_alert(alert_id: str) -> dict[str, Any]:
        safe_id = _check_id_or_400(alert_id)
        with write_transaction() as conn:
            cursor = conn.execute("DELETE FROM alerts WHERE id = ?", (safe_id,))
            if cursor.rowcount == 0:
                raise HTTPException(status_code=404, detail="Alert not found")
        return {"deleted": True, "id": safe_id}

    # -----------------------------------------------------------------------
    # Overdue Medication Caregiver Monitoring
    # -----------------------------------------------------------------------

    @application.get("/api/medications/overdue")
    def get_overdue_medications(
        simulate: bool = Query(default=False),
        member_id: Optional[str] = Query(default=None),
        date: Optional[str] = Query(default=None),
    ) -> dict[str, Any]:
        safe_member_id = _check_id_or_400(member_id) if member_id is not None else None
        if date is not None:
            try:
                target_date = validate_iso_date(date)
            except ValueError as exc:
                raise HTTPException(status_code=422, detail=str(exc)) from exc
        else:
            target_date = dt.date.today().isoformat()

        with read_connection() as conn:
            members = [
                _row_to_member(r)
                for r in conn.execute("SELECT * FROM members ORDER BY created_at ASC").fetchall()
            ]
            prescriptions = [
                _row_to_prescription(r)
                for r in conn.execute(
                    "SELECT * FROM prescriptions WHERE active = 1 ORDER BY created_at ASC"
                ).fetchall()
            ]
            dose_logs = [
                _row_to_dose_log(r)
                for r in conn.execute(
                    "SELECT * FROM dose_logs WHERE date = ?",
                    (target_date,),
                ).fetchall()
            ]

        items = _compute_overdue_meds(
            members=members,
            prescriptions=prescriptions,
            dose_logs=dose_logs,
            target_date=target_date,
            simulate=simulate,
            member_id=safe_member_id,
        )
        return {
            "date": target_date,
            "simulated": simulate,
            "count": len(items),
            "items": items,
        }

    # -----------------------------------------------------------------------
    # Auto-Generated Bilingual Draft Messages & Communication Logs
    # -----------------------------------------------------------------------

    @application.post(
        "/api/communications/generate-draft",
        response_model=AutoDraftMessageResponse,
    )
    def generate_draft_message(payload: AutoDraftMessageRequest) -> dict[str, Any]:
        now = utc_now_iso()
        draft_id: Optional[str] = None
        with write_transaction() as conn:
            m_row = conn.execute(
                "SELECT * FROM members WHERE id = ?",
                (payload.member_id,),
            ).fetchone()
            if m_row is None:
                raise HTTPException(
                    status_code=404,
                    detail=f"Member '{payload.member_id}' not found",
                )
            member = _row_to_member(m_row)

            prescription: Optional[dict[str, Any]] = None
            if payload.prescription_id is not None:
                rx_row = conn.execute(
                    "SELECT * FROM prescriptions WHERE id = ?",
                    (payload.prescription_id,),
                ).fetchone()
                if rx_row is None:
                    raise HTTPException(
                        status_code=404,
                        detail=f"Prescription '{payload.prescription_id}' not found",
                    )
                prescription = _row_to_prescription(rx_row)
            elif payload.kind == "missed_dose":
                rx_row = conn.execute(
                    "SELECT * FROM prescriptions WHERE member_id = ? AND active = 1 ORDER BY created_at ASC LIMIT 1",
                    (payload.member_id,),
                ).fetchone()
                if rx_row is not None:
                    prescription = _row_to_prescription(rx_row)

            composed = _compose_auto_draft(
                member=member,
                kind=payload.kind,
                tone=payload.tone,
                lang=payload.lang,
                prescription=prescription,
                slot=payload.slot,
                landmark=payload.landmark,
                latitude=payload.latitude,
                longitude=payload.longitude,
            )

            if payload.save_to_drafts:
                draft_id = new_id("drf")
                draft_kind = "sos" if payload.kind == "sos" else "message"
                conn.execute(
                    """
                    INSERT INTO drafts (id, kind, member_id, title, payload_json, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                    (
                        draft_id,
                        draft_kind,
                        payload.member_id,
                        composed["subject"],
                        json.dumps(
                            {
                                "kind": payload.kind,
                                "prescription_id": payload.prescription_id or (prescription["id"] if prescription else ""),
                                "slot": payload.slot or "",
                                "subject": composed["subject"],
                                "message": composed["message"],
                                "recipient_phone": composed["recipient_phone"],
                                "whatsapp_url": composed["whatsapp_url"],
                                "sms_url": composed["sms_url"],
                                "maps_url": composed["maps_url"],
                                "lang": composed["lang"],
                                "tone": composed["tone"],
                            }
                        ),
                        now,
                    ),
                )

        return {
            "draft_id": draft_id,
            "subject": composed["subject"],
            "message": composed["message"],
            "recipient_phone": composed["recipient_phone"],
            "whatsapp_url": composed["whatsapp_url"],
            "sms_url": composed["sms_url"],
            "lang": composed["lang"],
            "tone": composed["tone"],
        }

    @application.get("/api/communications", response_model=list[CommunicationOut])
    def list_communications(
        member_id: Optional[str] = Query(default=None),
        channel: Optional[str] = Query(default=None),
        status_filter: Optional[str] = Query(default=None, alias="status"),
    ) -> list[dict[str, Any]]:
        clauses: list[str] = []
        params: list[Any] = []
        if member_id is not None:
            clauses.append("member_id = ?")
            params.append(_check_id_or_400(member_id))
        if channel is not None:
            if channel not in ("sms", "whatsapp", "call", "in_app", "draft"):
                raise HTTPException(status_code=422, detail="Invalid communication channel")
            clauses.append("channel = ?")
            params.append(channel)
        if status_filter is not None:
            if status_filter not in ("draft", "sent", "logged"):
                raise HTTPException(status_code=422, detail="Invalid communication status")
            clauses.append("status = ?")
            params.append(status_filter)

        sql = "SELECT * FROM communications"
        if clauses:
            sql += " WHERE " + " AND ".join(clauses)
        sql += " ORDER BY created_at DESC, rowid DESC"

        with read_connection() as conn:
            rows = conn.execute(sql, params).fetchall()
            return [_row_to_communication(r) for r in rows]

    @application.post(
        "/api/communications",
        response_model=CommunicationOut,
        status_code=status.HTTP_201_CREATED,
    )
    def create_communication(payload: CommunicationCreate) -> dict[str, Any]:
        comm_id = new_id("com")
        now = utc_now_iso()
        with write_transaction() as conn:
            member_name = payload.member_name
            recipient_phone = payload.recipient_phone
            if payload.member_id is not None:
                m_row = conn.execute(
                    "SELECT * FROM members WHERE id = ?",
                    (payload.member_id,),
                ).fetchone()
                if m_row is None:
                    raise HTTPException(
                        status_code=404,
                        detail=f"Member '{payload.member_id}' not found",
                    )
                if not member_name:
                    member_name = m_row["name"]
                if not recipient_phone:
                    recipient_phone = m_row["phone"]

            conn.execute(
                """
                INSERT INTO communications (
                    id, member_id, member_name, channel, tone, lang,
                    recipient_phone, subject, message, status, prescription_id, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    comm_id,
                    payload.member_id,
                    member_name,
                    payload.channel,
                    payload.tone,
                    payload.lang,
                    recipient_phone,
                    payload.subject,
                    payload.message,
                    payload.status,
                    payload.prescription_id,
                    now,
                ),
            )

            if payload.create_alert:
                alert_id = new_id("alt")
                conn.execute(
                    """
                    INSERT INTO alerts (
                        id, member_id, category, severity, title, message,
                        action_type, action_payload_json, is_read, created_at
                    )
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        alert_id,
                        payload.member_id,
                        "system",
                        "info",
                        payload.subject or f"Caregiver {payload.channel.upper()} logged for {member_name or 'Family'}",
                        payload.message[:500],
                        "open_communication",
                        json.dumps({"communication_id": comm_id, "channel": payload.channel}),
                        0,
                        now,
                    ),
                )

            row = conn.execute("SELECT * FROM communications WHERE id = ?", (comm_id,)).fetchone()
        return _row_to_communication(row)

    # -----------------------------------------------------------------------
    # PWA Root Asset Serving & Optional Static Web Mount
    # (never shadows /api/*, /docs, /redoc, /openapi.json)
    # -----------------------------------------------------------------------

    @application.api_route(
        "/api/{unmatched:path}",
        methods=["GET", "POST", "PUT", "PATCH", "DELETE"],
        include_in_schema=False,
    )
    def api_not_found(unmatched: str) -> None:
        raise HTTPException(status_code=404, detail=f"API endpoint '/api/{unmatched}' not found")

    @application.get("/manifest.webmanifest", include_in_schema=False)
    def serve_manifest() -> FileResponse:
        return _serve_web_file("manifest.webmanifest", "application/manifest+json")

    @application.get("/sw.js", include_in_schema=False)
    def serve_service_worker() -> FileResponse:
        return _serve_web_file(
            "sw.js",
            "application/javascript",
            extra_headers={
                "Service-Worker-Allowed": "/",
                "Cache-Control": "no-cache",
            },
        )

    @application.get("/icon-192.png", include_in_schema=False)
    def serve_icon_192() -> FileResponse:
        return _serve_web_file("icon-192.png", "image/png")

    @application.get("/icon-512.png", include_in_schema=False)
    def serve_icon_512() -> FileResponse:
        return _serve_web_file("icon-512.png", "image/png")

    @application.get("/icon.svg", include_in_schema=False)
    def serve_icon_svg() -> FileResponse:
        return _serve_web_file("icon.svg", "image/svg+xml")

    @application.get("/", include_in_schema=False)
    def serve_index() -> FileResponse:
        return _serve_web_file("index.html", "text/html; charset=utf-8")

    web_dir = _get_web_dir()
    if (web_dir / "index.html").is_file():
        application.mount("/", StaticFiles(directory=str(web_dir), html=True), name="web")

    return application


app = create_app()
