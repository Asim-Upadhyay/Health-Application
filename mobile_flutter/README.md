# Health App — Flutter Native Mobile App (`mobile_flutter/`)

Native cross-platform Android & iOS mobile application implementing the **Health App Clinical System v4** (Cool Alabaster Light & Midnight Obsidian Slate Dark), bilingual `EN / नेपाली`, Nepal `102` + HAMS Hospital Emergency Hub, Blood Compatibility Matrix, Caregiver Auto-Drafts, Drug-Allergy Guard, and interactive 5-step tour.

## Quick Start (Android)

```bash
cd mobile_flutter
flutter pub get

# Verify static analysis & 16 widget tests
flutter analyze
flutter test

# Run on connected Android phone (USB debugging enabled)
flutter run

# Or build a standalone Android release APK
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Connect to Local FastAPI Backend
Start the backend on your PC (`uvicorn app.main:app --host 0.0.0.0 --port 8000`) and pass your PC's Wi-Fi IP:
```bash
flutter run --dart-define=HEALTH_API_BASE_URL=http://<YOUR_PC_IP>:8000
```
The app works 100% offline even when no backend server is running.
