# Health App — Flagship Product Specification & Live Sales Demo Playbook

**Document Owner:** Product Management & Business Analysis  
**Version:** 2.0 (Flagship Client Demo Release)  
**Primary Market:** Nepal (`EN` / `नेपाली`) & Global Diaspora Caregivers (12+ Supported Country Dial Codes)  
**Target Platforms:** Native Mobile App (Flutter iOS/Android) & Installable Mobile Web App (PWA)

---

## 1. Executive Value Proposition & Target Personas

### Executive Pitch
**Health App** transforms scattered paper prescriptions, WhatsApp lab photos, and forgotten pill schedules into a calm, luxury-grade, bilingual (`EN / नेपाली`) family health companion—engineered so any caregiver can monitor daily adherence, track vital trends, and manage an entire household's medical vault in **under 30 seconds a day**.

### Core Commercial Proof Points
| Pillar | Caregiver & Clinic Impact |
| :--- | :--- |
| **Glanceable Daily Command (`Home`)** | An animated **Daily Adherence Ring** paired with **Health Vitals Sparklines** (Blood Pressure, Blood Glucose, Heart Rate, SpO₂) gives caregivers instant peace of mind at a glance. |
| **Zero-Friction Medication Adherence (`Meds`)** | 1-tap `48px+` dose check-offs grouped by **Morning / Afternoon / Evening / Night** eliminate missed or double-dosed pills for chronic conditions (hypertension, diabetes, thyroid). |
| **Instant ER & Clinic Readiness (`Reports` & `Family`)** | Every family member's **Emergency Medical ID** (Blood Group, Critical Allergies, Active Meds, 1-Tap Emergency Contact) and categorized **Lab / Discharge PDFs (`<= 15 MB`)** are accessible in 2 taps during a 5-minute OPD follow-up or emergency room visit. |
| **Built for Nepal, Ready Globally** | Native **English & नेपाली** interface, **Light & Dark Mode** luxury Clinical Teal design system, **12+ Country Code Selector** (`+977` Nepal default + global diaspora E.164 validation), Google Cloud sync, and offline-resilient **Drafts**. |

### Target Personas

| Persona | Profile & Context | Primary Pain Points | How Health App Wins |
| :--- | :--- | :--- | :--- |
| **1. Family Caregiver — `Asim Upadhyay`** *(Primary Buyer / Daily Coordinator)* | Working adult (age 28–50) in Kathmandu, Pokhara, or abroad (diaspora in US, UK, Australia, UAE, Japan) coordinating care for aging parents and family. | Juggling multiple paper prescriptions across households; interrupted mid-entry at pharmacy counters; worrying whether parents took evening doses or kept blood pressure stable. | Instant top-bar **Member Switcher**, **Home** Adherence Ring & Vitals sparklines, **Save Draft** for unfinished entries, **12+ Country Code Selector**, and cross-device cloud sync. |
| **2. Elderly Parents & Chronic-Care Patients — `Durga Parajuli` & `Tikaram Upadhyay`** *(Daily End-Users)* | Aging parents (age 55–80) managing 3–8 daily medications with strict meal rules (*before/after food*) and regular BP/glucose monitoring. | Cluttered health apps with tiny buttons, blinding white screens at night, confusing nested menus, and English-only medical jargon. | Strictly **4 focused tabs**, large **48px+** touch targets, glare-free **Dark Mode** for nighttime doses, **1-tap circular check rings**, and natural **नेपाली** language mode. |
| **3. Clinic Follow-Up, Pharmacy & ER Counter** *(Influencer / B2B Partner)* | OPD doctors, hospital discharge nurses, and pharmacists reviewing patient history in 3–5 minutes. | Patients forget old prescriptions, arrive with torn blister packs, or cannot recall drug allergies during emergencies. | **Family** tab surfaces a dedicated **Emergency Medical ID** (Blood Group, red Allergy pills, active meds, emergency contact); **Reports** filter by *Lab, Discharge, Prescription, Visit* with attached PDFs/photos. |

---

## 2. Information Architecture, 4-Tab Flagship Shell & Luxury Clinical Teal Design System

Most healthcare apps fail adoption because they look and feel like hospital ERP portals. Health App enforces **five non-negotiable UX laws**: strictly 4 flagship tabs, thumb-zone primary actions, progressive disclosure, `48px` minimum touch targets, and an adaptive Light/Dark luxury Clinical Teal visual system.

### 2.1 The 4-Tab Flagship Architecture (`Home`, `Meds`, `Reports`, `Family`)
Every household care task maps cleanly to one of four intuitive mental models—zero hamburger menus, zero nested settings trees:

| Tab | Label (`EN / नेपाली`) | Core Job-to-be-Done | Primary Modules & Capabilities | Contextual Lower-Right FAB |
| :--- | :--- | :--- | :--- | :--- |
| **1. Home** | `Home` / `होम` | *"How is my family doing today?"* | • **Daily Adherence Ring:** Live circular progress gauge (`%` taken, `X / Y doses`, streak cue)<br>• **Health Vitals Sparklines:** Compact 7-day trend cards for **Blood Pressure (`mmHg`)**, **Blood Glucose (`mg/dL`)**, **Heart Rate (`bpm`)**, and **SpO₂ (`%`)** with status badges<br>• **Up Next Card:** Immediate next due dose with 1-tap check-off & pending Drafts shortcut | **`+ Med`** / **`+ Quick Add`** |
| **2. Meds** | `Meds` / `औषधि` | *"What pills need to be taken right now?"* | • **Today** checklist grouped by *Morning / Afternoon / Evening / Night* with 1-tap `48px` check rings & meal rules<br>• **All** prescriptions view (Active & Paused) with dosage, doctor, and edit/pause controls | **`+ Med`** *(Add Prescription)* |
| **3. Reports** | `Reports` / `रिपोर्टहरू` | *"Where is last month's lab result or discharge slip?"* | • Filterable clinical vault (`All`, `Lab`, `Discharge`, `Prescription`, `Visit`)<br>• Inline PDF/image attachments up to **`15 MB`** with provider & date metadata | **`+ Upload`** *(Add Medical Report)* |
| **4. Family** | `Family` / `परिवार` | *"Who needs care, and what is their emergency info?"* | • Household member cards (`Asim Upadhyay`, `Durga Parajuli`, `Tikaram Upadhyay`)<br>• **Emergency Medical ID:** High-contrast clinical card highlighting **Blood Group**, **Critical Allergies** (red alert badges), **Active Critical Meds**, and **1-Tap Emergency Contact** | **`+ Member`** *(Add Family Member)* |

### 2.2 Ergonomic Shell & Thumb-Zone Architecture
```text
┌──────────────────────────────────────────────────────────┐
│ [Logo] Health App  [● Synced] [☀/☾] [EN/ने] [?] [Drafts] │ ← Slim Top Bar (utility only)
│ [ ● All ] [ Asim Upadhyay ] [ Durga Parajuli ] [ Tikaram Upadhyay ] [+]  │ ← Sticky Member Switcher (1-tap)
├──────────────────────────────────────────────────────────┤
│  ┌────────────────────┐  ┌────────────────────────────┐  │
│  │  Adherence Ring    │  │  Health Vitals Sparklines  │  │ ← Flagship Home Overview /
│  │     83% (5/6)      │  │  BP 122/78  ·  Sugar 104   │  │   Meds / Reports / Family
│  └────────────────────┘  └────────────────────────────┘  │   Emergency Medical ID
│                                                          │
│   Focused Card Stream (Zero Visual Noise)                │
│                                                          │
│                                           [ + Action ]   │ ← Thumb-Zone Primary FAB
├──────────────────────────────────────────────────────────┤
│   [ Home ]     [ Meds ]     [ Reports ]     [ Family ]   │ ← Fixed 4-Tab Bottom Bar (64–72px)
└──────────────────────────────────────────────────────────┘
```

### 2.3 Luxury Clinical Teal Design System (Light Mode & Dark Mode)
Health App ships with a curated dual-mode **Luxury Clinical Teal** palette engineered for hospital-grade calm in daylight (**Light Mode**) and glare-free comfort during late-night medication checks (**Dark Mode**). Both themes respect OS `prefers-color-scheme` on first launch and offer an instant **1-tap `☀ / ☾` toggle** in the top bar while maintaining **WCAG AA+** text contrast.

| Semantic Token | Light Mode Hex | Dark Mode Hex | Clinical & UI Purpose |
| :--- | :---: | :---: | :--- |
| **Canvas / Scaffold Background** | **`#F3F8F7`** | **`#0B1416`** | Signature cool mist-teal daylight canvas / deep obsidian-teal night canvas |
| **Primary Clinical Teal** | **`#0B6E68`** | **`#14B8A6`** | Primary CTAs, active tab indicator, FAB, Adherence Ring progress, brand mark |
| **Primary Deep / Accent Hover** | `#085450` | `#2DD4BF` | Active button pressed states, emphasized labels, sparkline accent strokes |
| **Primary Soft Tint / Container** | `#E2F3F0` | `#112E2E` | Selected navigation pills, clinical category chips, subtle icon badges |
| **Elevated Card Surface** | `#FFFFFF` | `#122023` | Crisp flat cards (`16–20px` radius, `1px` hairline border, soft luxury elevation) |
| **Soft / Inset Surface** | `#EAF2F0` | `#182B2F` | Input fields, segmented controls, secondary vital sparkline wells |
| **Hairline Border / Divider** | `#D7E6E3` | `#21383D` | Structural card outlines, list dividers, form field borders |
| **Primary Typography Ink** | `#0C1F1D` | `#ECFDFB` | High-contrast primary headings, medication names, vital readings |
| **Muted Metadata Ink** | `#4A6561` | `#8BA8A5` | Secondary dosages, dates, helper labels, inactive tab icons |
| **Success (Dose Taken / Online)** | `#15803D` *(bg `#DCFCE7`)* | `#22C55E` *(bg `#0F2E1E`)* | Taken check rings, adherence milestones, live cloud sync dot |
| **Alert (Allergies / Emergency / Error)** | `#DC2626` *(bg `#FEE2E2`)* | `#F87171` *(bg `#33171A`)* | Emergency Medical ID header, allergy pills, inline form validation errors |
| **Draft / Offline Amber** | `#B45309` *(bg `#FEF3C7`)* | `#FBBF24` *(bg `#33260F`)* | Top-bar saved Drafts badge, offline queue banner, elevated vital caution |

### 2.4 Progressive Disclosure & Accessibility Discipline
1. **Progressive Disclosure:** Default views show only what matters *right now* (today's Adherence Ring, current vital trends, and due doses). Full data-entry forms slide up in rounded bottom sheets; optional metadata (prescribing doctor, clinical notes) never blocks quick capture.
2. **Draft-First Forgiveness:** Interrupted by a phone call at the pharmacy? Tapping **Save Draft** preserves partial entries and attached files inside the top-bar amber **Drafts** badge without polluting active medical records.
3. **48px Minimum Touch Targets:** Every dose ring, button, country-code picker trigger, and bottom navigation tab strictly enforces `>= 48×48 px` hit zones for effortless one-handed thumb navigation and senior accessibility.

---

## 3. Authentication, Country Code Selector & Complete Validation Matrix

### 3.1 Dual Sign-In Architecture
| Auth Method | Intended Audience | Flow & Session Behavior |
| :--- | :--- | :--- |
| **Google Sign-In (Cloud)** | Multi-device families, diaspora caregivers, and clinics requiring automatic cloud backup. | 1-tap OAuth via Google / Firebase Auth; binds household records across mobile and web devices. |
| **Name & Phone Sign-In + Country Code Selector** | Password-free regional and international onboarding. | Validates **Full Name** (Latin or Devanagari) + **Country Code Selector** (12+ supported dial codes, defaulting to Nepal `🇳🇵 +977`) + local subscriber number, normalizing to canonical **E.164**. |

### 3.2 Country Code Selector Specification (14 Supported Dial Codes + Global E.164)
The Sign-In form pairs a searchable **Country Code Selector** (`flag + ISO + dial code`) with a formatted local subscriber input. Defaults to **Nepal (`+977`)** while supporting major global diaspora corridors out of the box:

| # | Country | ISO | Dial Code | Local Subscriber Rule & Length | Example Placeholder |
| :-: | :--- | :-: | :---: | :--- | :--- |
| 1 | **Nepal** *(Default)* | `NP` | **`+977`** | Strictly **10 digits** starting with `98` or `97` (NTC & Ncell mobile; `^9[78]\d{8}$`) | `+977 9841234567` |
| 2 | **India** | `IN` | **`+91`** | **10 digits** starting with `6–9` (`^[6-9]\d{9}$`) | `+91 9876543210` |
| 3 | **United States** | `US` | **`+1`** | **10 digits** NANP format (`^[2-9]\d{9}$`) | `+1 415 555 0199` |
| 4 | **Canada** | `CA` | **`+1`** | **10 digits** NANP format (`^[2-9]\d{9}$`) | `+1 416 555 0199` |
| 5 | **United Kingdom** | `GB` | **`+44`** | **10 digits** mobile/subscriber (`^7\d{9}$` or `^\d{10}$`, strips leading `0`) | `+44 7700 900123` |
| 6 | **Australia** | `AU` | **`+61`** | **9 digits** mobile (`^4\d{8}$`, strips leading `0`) | `+61 412 345 678` |
| 7 | **United Arab Emirates** | `AE` | **`+971`** | **9 digits** (`^5\d{8}$`, strips leading `0`) | `+971 50 123 4567` |
| 8 | **Qatar** | `QA` | **`+974`** | **8 digits** (`^[3567]\d{7}$`) | `+974 5512 3456` |
| 9 | **Saudi Arabia** | `SA` | **`+966`** | **9 digits** (`^5\d{8}$`, strips leading `0`) | `+966 50 123 4567` |
| 10 | **Japan** | `JP` | **`+81`** | **10 digits** mobile (`^[789]0\d{8}$`, strips leading `0`) | `+81 90 1234 5678` |
| 11 | **South Korea** | `KR` | **`+82`** | **9–10 digits** (`^1[0-9]\d{7,8}$`, strips leading `0`) | `+82 10 1234 5678` |
| 12 | **Singapore** | `SG` | **`+65`** | **8 digits** (`^[89]\d{7}$`) | `+65 9123 4567` |
| 13 | **Malaysia** | `MY` | **`+60`** | **9–10 digits** (`^1\d{8,9}$`, strips leading `0`) | `+60 12 345 6789` |
| 14 | **Germany** | `DE` | **`+49`** | **10–11 digits** (`^1[567]\d{8,9}$`, strips leading `0`) | `+49 151 23456789` |
| + | **Other / Global E.164** | `INTL` | **`+…`** | Generic E.164 fallback: **`+` + `10–15` total digits**, no leading `0` after `+` (`^\+[1-9]\d{9,14}$`) | `+33 612345678` |

**Normalization Pipeline (Before Validation & Persistence):**
1. Strips spaces, hyphens (`-`), parentheses `()`, and dots.
2. If the user pastes a full international number matching the selected dial code (e.g., `+977 9841234567` while `+977` is selected), automatically strips the duplicate prefix to prevent `+977977...`.
3. For trunk-prefixed regions (`AU`, `GB`, `AE`, `SA`, `JP`, `KR`, `MY`, `DE`), cleanly removes a single leading local `0` before prepending the dial code.
4. Persists strictly in canonical **E.164** format (e.g., `+9779841234567`, `+14155550199`).

### 3.3 End-to-End Field & Payload Validation Matrix

| Domain | Field / Rule | Constraints & Exact Validation Logic | User-Facing Error / Handling |
| :--- | :--- | :--- | :--- |
| **Auth — Name** | Full Name | Required; trimmed length **`2–60` characters**. Permits Latin (`A–Z, a–z`), Devanagari (`\u0900–\u097F`), spaces, hyphens (`-`), apostrophes (`'`), and periods (`.`). Rejects digits-only, symbols-only, and control chars. | *"Enter your name (2–60 letters in English or नेपाली)."* |
| **Auth — Phone** | Country Code + Local Number | Selected dial code from the 14-country picker + local digits validated against country-specific length/prefix rule (e.g., Nepal `^\+9779[78]\d{8}$`) and canonical E.164 (`^\+[1-9]\d{9,14}$`). | *"Enter a valid phone number for the selected country (e.g., +977 98XXXXXXXX)."* |
| **Members & Emergency ID** | `name` | Required; trimmed; backend `1–120` chars (UI enforces clean `2–60` chars). | *"Member name is required."* |
| | `relation` | Optional; trimmed; `<= 60` chars (e.g., *Self, Mother, Father, Spouse, Child*). | Trimmed silently; blocks `> 60` chars. |
| | `blood_group` | Strict allowlist: `""`, `A+`, `A-`, `B+`, `B-`, `AB+`, `AB-`, `O+`, `O-`, `Unknown`. | *"Select a valid blood group."* |
| | `allergies` | Optional list; max **`50` items**, each trimmed `<= 100` chars; case-insensitive auto-deduplication; surfaced in red badges on the **Emergency Medical ID**. | *"Each allergy must be under 100 characters."* |
| | `emergency_contact` / `notes` | Emergency contact name/phone validated via E.164 phone validator when provided; `notes <= 2000` chars; `color_idx` integer `0–20`. | Inline counter & phone format validation. |
| **Health Vitals** | BP, Glucose, HR, SpO₂ | Numeric clinical bounds guard: Systolic `60–260 mmHg`, Diastolic `30–160 mmHg`, Glucose `30–600 mg/dL`, Heart Rate `30–220 bpm`, SpO₂ `50–100%`. | Rejects impossible clinical outliers with friendly inline guidance. |
| **Prescriptions** | `member_id` | Required; safe ID (`^[A-Za-z0-9_-]{1,64}$`); must match an existing member (`404` if missing). | *"Select a family member."* |
| | `name` | Required; trimmed; `1–200` chars (medicine name). | *"Medicine name is required."* |
| | `slots` | Required; **`1–4` slots** from `{morning, afternoon, evening, night}`; auto-deduplicated preserving chronological order. | *"Choose at least one time slot."* |
| | `dosage`, `meal_rule`, `doctor`, `notes` | Optional trimmed strings: `dosage <= 120`, `meal_rule <= 120`, `doctor <= 120`, `notes <= 2000`; `active` boolean (`true`/`false`). | Optional; never blocks fast capture. |
| **Dose Logs** | `date`, `prescription_id`, `slot` | Strict ISO calendar date `YYYY-MM-DD`; valid existing `prescription_id`; valid `slot` enum. Idempotent toggle drives the **Home Adherence Ring** live. | Rejects invalid calendar dates (e.g., `2026-02-30`). |
| **Reports (Summaries)** | `member_id`, `title`, `date` | Existing `member_id`; `title` required trimmed `1–200` chars; `date` strict ISO `YYYY-MM-DD`. | *"Add a report title and valid date."* |
| | `category`, `provider`, `notes` | `category <= 80` chars (UI chips: `Lab`, `Discharge`, `Prescription`, `Visit`; API default `General`); `provider <= 160` chars; `notes <= 10,000` chars. | Defaults cleanly if unselected. |
| **File Uploads** | Size Limit | Strict **`<= 15 MB`** (`15,728,640` bytes), verified via `64 KB` streaming chunks; rejects empty (`0`-byte) files (`413` / `400`). | *"File exceeds the 15 MB limit."* |
| | Safe MIME Allowlist | Strictly permits: `application/pdf`, `image/jpeg`, `image/png`, `image/webp`, `image/gif`, `image/heic`, `image/heif`, `text/plain`, `text/csv`, `application/msword`, `application/vnd.openxmlformats-officedocument.wordprocessingml.document`. | *"Unsupported file type. Upload a PDF, image, or document."* |
| | Filename & Storage Security | Strips directory paths & unsafe characters (`[^\w.\- ()]+`), max `200` chars; stored with server-generated UUID; served with `X-Content-Type-Options: nosniff` and `X-Frame-Options: DENY`. | Blocks path traversal and executable uploads (`.exe`, `.html`, `.js`, `.svg`). |
| **Drafts** | `kind`, `member_id`, `title`, `payload` | `kind` required (`prescription` \| `summary`); `member_id` optional safe ID; `title <= 200` chars; flexible partial JSON `payload`. Supports file attachments (`owner_type = draft`). | Saves anytime even when required publish fields are incomplete. |
| | **Publish Draft** | Atomically validates `payload` against full **Prescription** or **Report** schema, migrates attached files to the published record, and removes the draft. | Highlights any missing required field(s) before publishing. |

---

## 4. Guided 5-Step App Tour Script (`EN` + `नेपाली`)

Completes in **under 35 seconds** on first sign-in and is replayable anytime via the top-bar `?` help button.

| Step | UI Spotlight Target | English Copy (`EN`) | Nepali Copy (`नेपाली`) |
| :---: | :--- | :--- | :--- |
| **1 of 5** | **Home Dashboard & Member Switcher** *(Tab 1 + Top strip)* | **Your Family's Health at a Glance**<br>Switch between family members in one tap at the top, and track today's Adherence Ring and Health Vitals right on **Home**. | **परिवारको स्वास्थ्य एकै नजरमा**<br>माथिबाट एक ट्यापमा परिवारका सदस्य छान्नुहोस्, र **होम** स्क्रिनमै आजको औषधि पालना रिङ र स्वास्थ्य मापन हेर्नुहोस्। |
| **2 of 5** | **Meds Tab & 1-Tap Dose Check** *(Tab 2)* | **Check Off Today's Medicines Easily**<br>Medicines are grouped by Morning, Afternoon, Evening, and Night. Tap the circular ring once when a dose is taken. | **आजको औषधि सजिलै चिन्ह लगाउनुहोस्**<br>औषधिहरू बिहान, दिउँसो, बेलुका र राति अनुसार देखिन्छन्। औषधि खाएपछि गोलो चिन्हमा एकपटक ट्याप गर्नुहोस्। |
| **3 of 5** | **Reports Vault & Drafts** *(Tab 3 + Top-bar Drafts + FAB)* | **Store Reports & Save Drafts Anytime**<br>Use the thumb-zone `+` button to upload lab PDFs or prescriptions up to 15 MB. Interrupted? Tap *Save Draft* and finish later. | **रिपोर्ट र अधुरा ड्राफ्ट सुरक्षित राख्नुहोस्**<br>तलको `+` बटनबाट १५ MB सम्मका ल्याब रिपोर्ट वा फोटो अपलोड गर्नुहोस्। व्यस्त हुनुहुन्छ? *ड्राफ्टमा राख्नुहोस्* थिचेर पछि पूरा गर्नुहोस्। |
| **4 of 5** | **Family & Emergency Medical ID** *(Tab 4)* | **Emergency Medical ID Always Ready**<br>Keep each member's Blood Group, Allergies, and Emergency Contact in one clear card for instant doctor or ER visits. | **आपत्कालीन मेडिकल आईडी सधैँ तयार**<br>डाक्टर वा आकस्मिक जाँचको लागि प्रत्येक सदस्यको रक्त समूह, एलर्जी र आपत्कालीन सम्पर्क एकै कार्डमा सुरक्षित राख्नुहोस्। |
| **5 of 5** | **EN/नेपाली, Dark Mode & Install** *(Top bar)* | **Bilingual, Day & Night Ready**<br>Switch between English and नेपाली or toggle Light and Dark Mode in one tap—and add Health App to your phone Home Screen. | **दुई भाषा र लाइट/डार्क मोड सुविधा**<br>एक ट्यापमा English/नेपाली वा लाइट र डार्क मोड बदल्नुहोस्, र दैनिक प्रयोगको लागि फोनको होम स्क्रिनमा राख्नुहोस्। |

**Tour Controls:** `Skip` / `छोड्नुहोस्` · `Back` / `पछाडि` · `Next` / `अर्को` · `Get Started` / `सुरु गर्नुहोस्`

---

## 5. Bilingual `EN / नेपाली` UX Copy Glossary

Warm, everyday Nepali crafted for both urban caregivers and elderly parents—avoiding stiff bureaucratic terminology.

### Navigation, Theme & Core Concepts
| English (`EN`) | नेपाली (`NE`) | Context / Usage |
| :--- | :--- | :--- |
| Health App | हेल्थ एप (Health App) | App title & splash header |
| Home | होम | Bottom Tab 1 (Overview, Ring & Vitals) |
| Meds | औषधि | Bottom Tab 2 (Daily Doses & Prescriptions) |
| Reports | रिपोर्टहरू | Bottom Tab 3 (Medical Summaries Vault) |
| Family | परिवार | Bottom Tab 4 (Profiles & Emergency Medical ID) |
| Today / All | आज / सबै | Segmented toggle on Meds tab |
| Drafts | ड्राफ्टहरू | Top-bar amber badge & drafts drawer |
| Light Mode / Dark Mode | लाइट मोड / डार्क मोड | Top-bar `☀ / ☾` theme switcher |
| Synced / Offline | सिङ्क भयो / अफलाइन | Live status dot in top bar |
| App Tour | एप गाइड | Help / replay onboarding button |

### Adherence, Vitals & Time Slots
| English (`EN`) | नेपाली (`NE`) | Context / Usage |
| :--- | :--- | :--- |
| Daily Adherence | दैनिक औषधि पालना | Home Adherence Ring card title |
| Health Vitals | स्वास्थ्य मापन | Home sparkline trends section |
| Blood Pressure | रक्तचाप | BP sparkline card (`mmHg`) |
| Blood Sugar / Glucose | मधुमेह / सुगर | Glucose sparkline card (`mg/dL`) |
| Heart Rate | मुटुको धड्कन | Heart rate sparkline card (`bpm`) |
| Oxygen (SpO₂) | अक्सिजन स्तर | SpO₂ sparkline card (`%`) |
| Morning / Afternoon | बिहान / दिउँसो | Dose slots 1 & 2 |
| Evening / Night | बेलुका / राति | Dose slots 3 & 4 |
| Before meal / After meal / With meal | खानाअघि / खानापछि / खानासँगै | Meal rule chips |
| Taken / Due | खायो / लिन बाँकी | Dose completion state |

### Actions, Forms & Emergency Medical ID
| English (`EN`) | नेपाली (`NE`) | Context / Usage |
| :--- | :--- | :--- |
| + Med / + Upload / + Member | + औषधि / + रिपोर्ट / + सदस्य | Contextual thumb-zone FAB |
| Save / Publish | सुरक्षित गर्नुहोस् / सेभ गर्नुहोस् | Primary form submit |
| Save Draft / Resume Draft | ड्राफ्टमा राख्नुहोस् / ड्राफ्ट खोल्नुहोस् | Interruption-safe draft controls |
| Emergency Medical ID | आपत्कालीन मेडिकल आईडी | High-contrast card in Family tab |
| Emergency Contact | आपत्कालीन सम्पर्क | 1-tap call contact on Emergency ID |
| Blood Group | रक्त समूह | Emergency ID & Family card badge |
| Allergies | एलर्जी | Red clinical alert pills |
| Dosage / Doctor / Hospital | मात्रा / डाक्टर / अस्पताल | Prescription & report form fields |
| Lab / Discharge / Prescription / Visit | ल्याब / डिस्चार्ज / प्रिस्क्रिप्सन / जाँच | Report category filter chips |
| Attach File (PDF / Photo, max 15 MB) | फाइल जोड्नुहोस् (PDF / फोटो, अधिकतम १५ MB) | Report file upload dropzone |

### Authentication & Validation Messages
| English (`EN`) | नेपाली (`NE`) | Context / Usage |
| :--- | :--- | :--- |
| Continue with Google | Google बाट जारी राख्नुहोस् | Cloud OAuth CTA |
| Sign in with Name & Phone | नाम र फोनबाट लग-इन गर्नुहोस् | Local/global phone sign-in CTA |
| Country Code | देश कोड | 12+ Country Code Selector dropdown |
| Full Name | पूरा नाम | Auth name input |
| Phone Number | फोन नम्बर | Local phone input paired with country code |
| Enter a valid phone number | कृपया सही फोन नम्बर राख्नुहोस् | Inline country-aware validation error |
| File too large (max 15 MB) | फाइल ठूलो भयो (अधिकतम १५ MB) | Upload size ceiling rejection |
| Add to Home Screen | होम स्क्रिनमा राख्नुहोस् | Mobile PWA install prompt |

---

## 6. 5-Minute Live Client Sales Demo Playbook

### Pre-Demo 60-Second Readiness Checklist
- [ ] **Device Ready:** Open Health App on a mobile device (or `390×844` mobile preview frame) with Do Not Disturb enabled.
- [ ] **Neutral Demo Household Pre-Loaded:**
  - **`Asim Upadhyay`** *(Self / Primary Caregiver, `A+`, Phone `+977 9841234567`)*
  - **`Durga Parajuli`** *(Mother, `O+`, Allergy: `Penicillin`, Active Meds: Amlodipine 5mg Morning, Atorvastatin 10mg Night, Emergency Contact: `Asim Upadhyay`)*
  - **`Tikaram Upadhyay`** *(Father, `B+`, Allergy: `Sulfa drugs`, Active Meds: Losartan 50mg Morning)*
- [ ] **Sample Attachment:** Keep 1 clean medical PDF or lab image (`< 2 MB`, e.g., `HbA1c_Lipid_Panel.pdf`) ready for the live `Reports` upload step.
- [ ] **Theme Starting Point:** Start in **Light Mode (`#F3F8F7` / `#0B6E68`)** and **English (`EN`)** so the live Dark Mode and नेपाली switches create maximum visual contrast.

---

### Live Step-by-Step Script (5 Minutes)

#### `0:00 – 0:45` · Step 1: Frictionless Sign-In & 12+ Country Code Selector
* **Action:** Open the Sign-In screen. Point out **Continue with Google** (instant cloud sync) alongside **Name & Phone Sign-In**. Tap the **Country Code Selector** to reveal the 14 supported countries (defaulting to **`🇳🇵 +977 Nepal`**, scrolling briefly past **`🇮🇳 +91`**, **`🇺🇸 +1`**, **`🇬🇧 +44`**, **`🇦🇺 +61`**, **`🇦🇪 +971`**). Intentionally enter an invalid short number (`12345`) to trigger the crisp inline validation error, then enter **`Asim Upadhyay`** + **`9841234567`** under `+977` and sign in.
* **Talking Point:** *"Healthcare apps lose half their users at login. Health App offers 1-tap Google cloud sync plus password-free phone onboarding with a built-in 12+ Country Code Selector—tailored for Nepal `+977` on day one and immediately ready for diaspora caregivers in the US, UK, Australia, or Gulf states, with strict E.164 validation built in."*

#### `0:45 – 1:25` · Step 2: 5-Step App Tour, Instant `EN / नेपाली` & Luxury Light/Dark Mode
* **Action:** Tap briskly through the 5-step guided tour and click **Get Started**. In the top bar, tap **`EN / ने`** to switch the live UI to natural नेपाली (`होम`, `औषधि`, `रिपोर्टहरू`, `परिवार`), then tap the **`☀ / ☾`** theme button to glide from **Light Mode (`#F3F8F7` / `#0B6E68`)** into **Dark Mode (`#0B1416` / `#14B8A6`)**. Toggle back to the client's preferred language and mode.
* **Talking Point:** *"Zero training manual required. Five spotlight cards onboard even first-time senior users. One tap switches between natural English and Nepali without losing state, and our luxury Clinical Teal Light and Dark themes keep late-night medication checks gentle on aging eyes while preserving clinical contrast."*

#### `1:25 – 2:10` · Step 3: Flagship `Home` Tab — Adherence Ring & Health Vitals Sparklines
* **Action:** Tap **`Durga Parajuli`** in the sticky top **Member Switcher**. On Tab 1 (**`Home`**), spotlight the animated **Daily Adherence Ring** and scroll gently across the **Health Vitals Sparklines** (Blood Pressure `122/78 mmHg`, Fasting Glucose `104 mg/dL`, Heart Rate `72 bpm`, SpO₂ `98%`).
* **Talking Point:** *"This is the caregiver command center. Whether `Asim Upadhyay` is at the office or abroad, one tap on `Durga Parajuli` shows today's exact medication completion ring alongside 7-day Blood Pressure and Glucose trends—catching clinical drift days before an emergency."*

#### `2:10 – 3:00` · Step 4: `Meds` Tab — 1-Tap Check-Off + Save Draft & Publish
* **Action:** Switch to Tab 2 (**`Meds`**). Tap the large `48px` circular check ring next to `Durga Parajuli`'s Morning *Amlodipine 5mg (After meal)*—point out the green **Taken** state and live adherence update. Next, tap the thumb-zone **`+ Med`** FAB, enter *Metformin 500mg*, pick *Morning* & *Night*, and tap **`Save Draft`**. Point to the amber **`Drafts (1)`** pill lighting up in the top bar; open it, tap **Resume**, select *After meal*, and hit **`Publish`**.
* **Talking Point:** *"One tap logs a dose so nobody double-doses blood pressure medicine. And when real life interrupts at a busy pharmacy counter, `Save Draft` parks half-entered prescriptions safely in amber instead of losing work—ready to publish cleanly a minute later."*

#### `3:00 – 3:45` · Step 5: `Reports` Tab — `<= 15 MB` Clinical Document Vault
* **Action:** Switch to Tab 3 (**`Reports`**). Tap the thumb-zone **`+ Upload`** FAB, choose category **`Lab`**, enter title *HbA1c & Lipid Panel*, attach the sample PDF/image, and save. Show the categorized filter chips (`All`, `Lab`, `Discharge`, `Prescription`, `Visit`) and preview the newly stored document.
* **Talking Point:** *"No more digging through plastic folders or WhatsApp chats during a 5-minute OPD visit. Every lab PDF and discharge slip up to 15 MB is MIME-validated, securely stored, and filterable by family member in seconds."*

#### `3:45 – 4:25` · Step 6: `Family` Tab — Emergency Medical ID
* **Action:** Switch to Tab 4 (**`Family`**). Open **`Durga Parajuli`**'s **Emergency Medical ID** card, pointing out Blood Group **`O+`**, red **`Penicillin`** allergy pill, active critical medications, and **`Asim Upadhyay`** listed as 1-tap Emergency Contact. Briefly glance at **`Tikaram Upadhyay`**'s card to show multi-member separation.
* **Talking Point:** *"In an ER or ambulance, seconds matter. The Emergency Medical ID puts blood group, drug allergies, active prescriptions, and emergency contact on one unmistakable clinical card for every member of the household."*

#### `4:25 – 5:00` · Step 7: Install to Home Screen & Executive Close
* **Action:** Trigger **Add to Home Screen** (PWA install prompt) to show the Clinical Teal **Health App** icon launching full-screen like a native app.
* **Talking Point & Close:** *"We ship with zero app-store friction today—patients and caregivers install directly to their Home Screen in 5 seconds alongside our native Flutter iOS and Android builds. Everything you just saw—4 flagship tabs, Adherence Ring & Vitals, 12+ country codes, bilingual EN/नेपाली, Light/Dark modes, offline Drafts, and the 15 MB secure vault—is live and production-ready. Which clinic department or patient cohort should we launch our pilot with first?"*

---

### Quick Objection Handlers (Executive Cheat Sheet)
| Client Question | Crisp 10-Second Answer |
| :--- | :--- |
| *"Will elderly parents find 4 tabs too complex?"* | *"Every tab has one unmistakable job—Home, Meds, Reports, Family—paired with 48px+ targets, a 35-second guided tour, natural नेपाली mode, and glare-free Dark Mode."* |
| *"Can diaspora family members overseas sign in and help manage parents' care?"* | *"Yes—our Country Code Selector supports 14 major dial codes including Nepal `+977`, US/Canada `+1`, UK `+44`, Australia `+61`, and Gulf regions, backed by Google Cloud sync."* |
| *"What happens if internet drops inside a hospital basement?"* | *"Drafts and local caching preserve prescriptions and uploads safely offline and sync cleanly once signal returns—zero lost entries."* |
| *"How do you keep medical file uploads secure?"* | *"The backend streams uploads in 64 KB chunks, enforces a strict 15 MB limit, allowlists safe PDF/image/doc MIME types only, sanitizes filenames, isolates storage by UUID, and serves with `nosniff` + `DENY` framing headers."* |
| *"Can we white-label this for our hospital or pharmacy chain?"* | *"Yes—our tokenized Light/Dark design system and modular FastAPI + Flutter/PWA stack enable rapid branded pilot deployment without re-engineering."* |
