# Health App — Responsive Web PWA (`web/`)

Zero-build, offline-first Progressive Web App that renders as a full executive sidebar dashboard on desktop (`>= 960px`) and a native-feeling 5-tab mobile app on phones (`390×844`).

## Files
- `index.html` — Complete Executive Dashboard UI, Live 5-Step Interactive Spotlight Tour, bilingual `EN / नेपाली` state, Light & Dark themes, FastAPI live sync, and `localStorage` + `IndexedDB` offline fallback.
- `manifest.webmanifest` — Subpath-safe PWA manifest (`Health App`, standalone portrait display, theme `#0D7A72`).
- `sw.js` — Service Worker (`health-app-pwa-v10`) with network-first navigation and automatic in-place updates on app resume (no uninstall/reinstall required).
- `icon-192.png`, `icon-512.png`, `icon.svg` — Adaptive & maskable Android Home Screen icons.

## Quick Preview
Serve locally via FastAPI (`http://127.0.0.1:8000`) or any static server:
```bash
cd web
python3 -m http.server 8080
```
Then open `http://localhost:8080` in Chrome.
