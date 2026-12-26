# Health App — Family Healthcare & Emergency Dashboard

A production-grade, bilingual (**English / नेपाली**) family health management application built across three synchronized layers:

1. **Responsive Executive Web PWA (`web/`)** — Desktop sidebar + Bento dashboard & native-feeling mobile 5-tab PWA with seamless in-place Service Worker auto-updates (`Add to Home Screen`).
2. **Python FastAPI + SQLite Backend (`backend/`)** — Fast async API with WAL-mode SQLite persistence, file uploads, drafts, vitals, allergy cross-reactivity checking, Nepal emergency directory, and `29/29` automated functional & non-functional tests.
3. **Native Flutter Mobile App (`mobile_flutter/`)** — Cross-platform Android & iOS mobile app (`0` analyzer issues, `16/16` widget tests) synced to the same clinical palette and feature set.

---

## Key Features

- **Real Family Circle:** Manage individual profiles (**Asim Upadhyay**, **Sami**, **Durga Parajuli**, **Tikaram Upadhyay** — editable anytime) with Blood Group, Allergies, Phone, and ICE contacts.
- **1-Tap Medication Schedule & Live Allergy Guard:** Daily Morning/Afternoon/Evening/Night check-off, pill supply counter (`Refill +30d`), and live clinical drug-allergy cross-reactivity warnings (Penicillin/Beta-lactam, Sulfa, NSAIDs).
- **Nepal Emergency & HAMS Hospital Hub:** Featured **HAMS Hospital, Dhumbarahi** (`01-4377404` 24/7 ER, `+977-9801904640` Road Ambulance, `+977-9801904643` Heli Rescue), Nepal national hotlines (`102`, `100`, `101`, `103`, `1115`, Red Cross Blood Bank `+977-1-4288485`), 4-stage live Ambulance GPS dispatch tracker, and full Blood Group Compatibility Matrix.
- **Caregiver Watch & Bilingual Auto-Drafts:** Surfaces pending/overdue medications and generates ready-to-send `Gentle` / `Urgent` / `SOS` reminders in **English** or **नेपाली** (WhatsApp, SMS, Copy, or Save Draft).
- **Medical Records & Safe Drafts:** Upload PDF/photo lab reports and clinical summaries, save unfinished forms as Drafts, and open a 1-tap **Doctor Visit Brief / Medical ID**.
- **Interactive 5-Step Spotlight Tour:** Live guided walkthrough across Desktop & Mobile views with clickable progress bar and Light/Dark mode (`Cool Alabaster` & `Midnight Obsidian Slate`).

---

## Repository Structure

```text
Health-Application/
├── web/                  # Installable Chrome PWA (index.html, manifest.webmanifest, sw.js, icons)
├── backend/              # Python FastAPI + SQLite API + pytest functional/non-functional tests
├── mobile_flutter/       # Native Flutter Android/iOS mobile app + widget tests
├── docs/                 # Product spec & demo walkthrough guide
└── .github/workflows/    # Free GitHub Pages auto-deploy workflow for the Chrome PWA
```

---

## 1. Clone the Repository

```bash
git clone https://github.com/Asim-Upadhyay/Health-Application.git
cd Health-Application
```

---

## 2. How to Run & Install on Your Android Phone

You have **three ways** to run **Health App** on Android depending on whether you want instant Home Screen installation with automatic updates, local Wi-Fi backend sync, or a native `.apk` file.

### Option A — Install on Android Chrome Home Screen (Free Auto-Updating PWA via GitHub Pages)
*Recommended if you never want to remove and reinstall files on your phone.*

1. In your GitHub repository, go to **Settings → Pages** and set **Source** to **GitHub Actions** (this repo includes `.github/workflows/pages.yml`, which publishes `web/` automatically on every push to `main` for **\$0 free**).
2. Open your live link in **Google Chrome on Android**:
   ```text
   https://Asim-Upadhyay.github.io/Health-Application/
   ```
3. Tap the Chrome **⋮ menu** (top-right) → **Add to Home screen** → **Install** (or tap the automatic **Install Health App** popup banner).
4. **Health App** now appears on your Android Home Screen as a full-screen standalone app. Every time new code is pushed to `main`, the Service Worker (`sw.js`) automatically updates the app on your phone the next time you open it—no uninstalling or reinstalling required.

---

### Option B — Run on Android Over Local Wi-Fi (With Live Python FastAPI + SQLite Backend)
*Best for testing or demoing the full Python FastAPI database & file-upload backend on your Android phone on the same Wi-Fi network.*

1. **Start the FastAPI backend on your computer** (listening on your LAN IP):
   ```bash
   cd backend
   python3 -m venv .venv
   source .venv/bin/activate        # On Windows PowerShell: .venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   uvicorn app.main:app --host 0.0.0.0 --port 8000
   ```
2. **Find your computer's local Wi-Fi IP address:**
   - **Windows:** run `ipconfig` → look for `IPv4 Address` (e.g., `192.168.1.42`)
   - **macOS / Linux:** run `hostname -I` or `ipconfig getifaddr en0`
3. **Open on your Android phone** (connected to the same Wi-Fi):
   - Open **Google Chrome** on Android and go to:
     ```text
     http://<YOUR_COMPUTER_IP>:8000
     ```
   - Tap Chrome's **⋮ menu → Add to Home screen** to pin **Health App** directly to your Android Home Screen.

---

### Option C — Build & Install the Native Android App (`.apk`) with Flutter
*Best if you want a standalone native Android `.apk` installed directly on your device.*

#### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.22`)
- [Android Studio](https://developer.android.com/studio) with **Android SDK Platform-Tools (`adb`)** installed
- On your Android phone:
  1. Go to **Settings → About phone** and tap **Build number** 7 times to unlock **Developer options**.
  2. Go to **Settings → Developer options** and enable **USB debugging**.
  3. Connect your Android phone to your computer with a USB cable and tap **Allow USB debugging** on the phone prompt.

#### Run Directly on Your Connected Android Phone
```bash
cd mobile_flutter
flutter pub get
flutter devices          # Confirm your Android device appears
flutter run
```

*(Optional: Connect the Flutter Android app to your computer's running FastAPI backend over Wi-Fi by passing your LAN IP):*
```bash
flutter run --dart-define=HEALTH_API_BASE_URL=http://<YOUR_COMPUTER_IP>:8000
```

#### Build a Shareable Android Release APK (`.apk`)
```bash
cd mobile_flutter
flutter pub get
flutter build apk --release
```
Your installable Android APK will be created at:
```text
mobile_flutter/build/app/outputs/flutter-apk/app-release.apk
```

#### Install the APK onto Your Android Phone
- **Via USB (`adb`):**
  ```bash
  adb install -r build/app/outputs/flutter-apk/app-release.apk
  ```
- **Without USB:** Copy `app-release.apk` to your phone (Google Drive / WhatsApp / USB transfer), tap it in your phone's **Files** app, allow **"Install unknown apps"** if prompted, and tap **Install**.

---

## 3. Running Locally on Desktop / Laptop & Running Tests

### Python FastAPI Backend + Web Dashboard
```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

# Start server (serves API + Web PWA at http://127.0.0.1:8000)
uvicorn app.main:app --reload --port 8000

# Run all 29 functional & non-functional QA tests
pytest -q
```

### Flutter Mobile App Tests
```bash
cd mobile_flutter
flutter pub get
flutter analyze
flutter test
```

---

## Module Guides
- [Web PWA Guide (`web/README.md`)](web/README.md)
- [FastAPI Backend API Guide (`backend/README.md`)](backend/README.md)
- [Flutter Android & iOS Guide (`mobile_flutter/README.md`)](mobile_flutter/README.md)
