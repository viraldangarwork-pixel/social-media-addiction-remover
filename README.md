# 🔒 FocusShield — Social Media Addiction Remover

> **Version:** 1.0.0 (MVP — Standalone Mode)
> **Platform:** iOS + Android (Flutter)
> **Backend:** FastAPI + PostgreSQL
> **Architecture:** Clean Architecture + Repository Pattern + DI

---

## 📋 Table of Contents

1. [Project Overview](#project-overview)
2. [Architecture](#architecture)
3. [V1 Features](#v1-features)
4. [Project Structure](#project-structure)
5. [Prerequisites](#prerequisites)
6. [Quick Start](#quick-start)
7. [Third-Party Integrations](#third-party-integrations)
8. [Platform-Specific Notes](#platform-specific-notes)
9. [Feature Flag System](#feature-flag-system)
10. [Security](#security)
11. [Build & Deploy](#build--deploy)
12. [Store Compliance](#store-compliance)
13. [Future SaaS Architecture](#future-saas-architecture)

---

## Project Overview

FocusShield is a **production-ready cross-platform mobile application** that helps users overcome social media addiction by:

- Blocking distracting apps during scheduled focus windows
- Suppressing notifications from blocked apps
- Providing motivational feedback and streak tracking
- Giving users full control over their digital wellness

### ⚠️ V1 Constraints
- **NO SaaS UI** — Standalone only
- **NO subscription screens**
- **NO parental control screens**
- **NO paid feature prompts**
- SaaS architecture is **prepared but not activated** (toggle via `enable_saas_mode = true`)

---

## Architecture

```
┌─────────────────────────────────────────────────────┐
│                  FocusShield App (Flutter)           │
│  ┌──────────────────────────────────────────────┐   │
│  │  Presentation Layer (UI / Widgets / Pages)   │   │
│  ├──────────────────────────────────────────────┤   │
│  │  Domain Layer (Use Cases / Entities)         │   │
│  ├──────────────────────────────────────────────┤   │
│  │  Data Layer (Repos / Local / Remote)         │   │
│  └──────────────────────────────────────────────┘   │
│           │                         │                │
│     Local Storage              HTTP / REST           │
│  (flutter_secure_storage)            │               │
└─────────────────────────────────────┼───────────────┘
                                      │
                         ┌────────────▼───────────┐
                         │   FastAPI Backend       │
                         │   (Python 3.11+)        │
                         │  ┌──────────────────┐  │
                         │  │  API Layer       │  │
                         │  │  Service Layer   │  │
                         │  │  Data Layer      │  │
                         │  └──────────────────┘  │
                         └────────────┬───────────┘
                                      │
                    ┌─────────────────┴──────────────┐
                    │         PostgreSQL + Redis       │
                    └─────────────────────────────────┘
```

### Design Patterns Used
- **Clean Architecture** — Separation of concerns across 3 layers
- **Repository Pattern** — Abstract data sources behind interfaces
- **Dependency Injection** — `get_it` (Flutter) + FastAPI `Depends()`
- **BLoC Pattern** — State management (flutter_bloc)
- **Feature Flags** — Remote config toggles via `/config` endpoint

---

## V1 Features

| Feature | Status | Notes |
|---------|--------|-------|
| Google OAuth | ✅ | Firebase Auth |
| Biometric Login | ✅ | Fingerprint / FaceID |
| PIN Fallback | ✅ | 6-digit encrypted PIN |
| Onboarding (4 screens) | ✅ | Animated walkthrough |
| App Selection | ✅ | Icon + search + categories |
| Schedule System | ✅ | Multiple rules, overlap check |
| Blocking Engine (Android) | ✅ | AccessibilityService + UsageStats |
| Blocking Engine (iOS) | ✅ | Screen Time API |
| Dashboard | ✅ | Graph + streak + glassmorphism |
| Light/Dark/System Theme | ✅ | Persisted locally |
| Feature Flag Backend | ✅ | `/config` endpoint |
| SaaS Module (hidden) | ✅ | Architected, not connected |

---

## Project Structure

```
focusshield/
├── mobile/                          # Flutter application
│   ├── lib/
│   │   ├── core/
│   │   │   ├── config/              # App config, env, constants
│   │   │   ├── di/                  # Dependency injection
│   │   │   ├── error/               # Failures & exceptions
│   │   │   ├── network/             # HTTP client, interceptors
│   │   │   ├── storage/             # Secure + local storage
│   │   │   └── utils/               # Shared utilities
│   │   ├── features/
│   │   │   ├── auth/                # Authentication
│   │   │   ├── onboarding/          # First-time walkthrough
│   │   │   ├── dashboard/           # Home & analytics
│   │   │   ├── app_selection/       # Choose apps to block
│   │   │   ├── schedule/            # Blocking schedules
│   │   │   ├── blocking/            # Core blocking engine
│   │   │   └── saas_module/         # Future SaaS (hidden in V1)
│   │   ├── services/                # Platform services
│   │   ├── theme/                   # Design system
│   │   └── main.dart
│   ├── android/                     # Android-specific
│   ├── ios/                         # iOS-specific
│   └── pubspec.yaml
├── backend/                         # FastAPI application
│   ├── app/
│   │   ├── api/                     # Route handlers
│   │   ├── core/                    # Config, security, DB
│   │   ├── models/                  # SQLAlchemy models
│   │   ├── schemas/                 # Pydantic schemas
│   │   └── services/                # Business logic
│   ├── migrations/                  # Alembic migrations
│   ├── tests/                       # Backend tests
│   ├── main.py
│   └── requirements.txt
├── docs/                            # Documentation
│   ├── INTEGRATIONS.md              # Step-by-step integrations
│   ├── ANDROID_SETUP.md             # Android-specific setup
│   ├── IOS_SETUP.md                 # iOS-specific setup
│   ├── DATABASE_SCHEMA.md           # Full DB schema
│   ├── API_REFERENCE.md             # API documentation
│   └── STORE_COMPLIANCE.md         # Play Store + App Store notes
├── docker-compose.yml               # Local dev environment
├── .env.example                     # Environment variables template
└── README.md                        # This file
```

---

## Prerequisites

### General
- Flutter SDK 3.19+
- Dart 3.3+
- Python 3.11+
- PostgreSQL 15+
- Redis 7+ (optional, for caching)
- Docker & Docker Compose (for local dev)

### Accounts Required
- Firebase project (Google Auth + optional FCM)
- Google Play Console account (Android)
- Apple Developer account with FamilyControls entitlement (iOS)

---

## Quick Start

### 1. Clone & Setup
```bash
git clone <repo-url>
cd focusshield
cp .env.example .env
# Edit .env with your credentials
```

### 2. Start Backend (Docker)
```bash
docker-compose up -d postgres redis
cd backend
python -m venv venv && source venv/bin/activate
pip install -r requirements.txt
alembic upgrade head
uvicorn main:app --reload --port 8000
```

### 3. Run Flutter App
```bash
cd mobile
flutter pub get
flutter run
```

See [INTEGRATIONS.md](docs/INTEGRATIONS.md) for full third-party setup.

---

## Third-Party Integrations

See [docs/INTEGRATIONS.md](docs/INTEGRATIONS.md) for complete step-by-step guides:

- Firebase (Auth + optional FCM)
- Google OAuth 2.0
- Biometric Authentication
- Android Accessibility Service
- iOS Screen Time / FamilyControls
- PostgreSQL + Alembic
- JWT Security

---

## Platform-Specific Notes

### Android
- Requires **Accessibility Service** declaration in `AndroidManifest.xml`
- **UsageStatsManager** requires explicit user permission (Settings > Apps > Special App Access)
- **NotificationListenerService** requires user grant
- Boot receiver ensures service restarts after device reboot
- Battery optimization whitelist recommended

### iOS Limitations (Honest Assessment)

| Feature | Possible? | Method |
|---------|-----------|--------|
| Detect app launch | ✅ Yes | DeviceActivityMonitor |
| Block app in foreground | ⚠️ Partial | ManagedSettings (Shield UI) |
| Show custom block screen | ⚠️ Partial | Shield customization is limited |
| Suppress notifications | ❌ No | Not possible without MDM |
| Background monitoring | ✅ Yes | DeviceActivityReport |
| Custom blocking UI overlay | ❌ No | Apple does not allow app overlays |

iOS uses **Screen Time API** (FamilyControls + DeviceActivity + ManagedSettings) which requires:
- `FamilyControls` entitlement (must request from Apple)
- iOS 16.0+ minimum
- User explicitly grants "Screen Time" permission

---

## Feature Flag System

The app boots by fetching remote config:

```
GET /api/v1/config
→ { "enable_saas_mode": false, "enable_payments": false }
```

The mobile app conditionally loads modules:

```dart
if (config.enableSaasMode) {
  // Load SaaS module (empty shell in V1)
} else {
  // Load standalone module (V1 default)
}
```

To enable SaaS mode in future (single DB change):
```sql
UPDATE app_config SET enable_saas_mode = TRUE WHERE id = 1;
```

---

## Security

- JWT tokens with short expiry (15 min access, 7 day refresh)
- `flutter_secure_storage` for token storage (Keychain/Keystore)
- Encrypted local database (SQLCipher via drift)
- PIN stored as bcrypt hash, never plaintext
- No analytics without explicit user consent
- GDPR: data stays on-device; backend only stores minimal profile
- No tracking SDKs in V1

---

## Build & Deploy

### Android Release
```bash
cd mobile
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

### iOS Release
```bash
cd mobile
flutter build ipa --release
# Open Xcode → Product → Archive → Distribute
```

### Backend Deploy (Production)
```bash
# Using Docker
docker-compose -f docker-compose.prod.yml up -d

# Using Gunicorn
gunicorn main:app -w 4 -k uvicorn.workers.UvicornWorker -b 0.0.0.0:8000
```

---

## Store Compliance

### Google Play Store
- Accessibility Service usage must be **declared and justified** in store listing
- UsageStats permission **cannot** be granted at install time — user must enable manually
- App must not use Accessibility Service for data collection (only for blocking UI)
- See [docs/STORE_COMPLIANCE.md](docs/STORE_COMPLIANCE.md)

### Apple App Store
- FamilyControls entitlement requires **Apple approval** before submission
- App must not use Screen Time API for surveillance/monitoring of adults without consent
- See [docs/STORE_COMPLIANCE.md](docs/STORE_COMPLIANCE.md)

---

## Future SaaS Architecture

When `enable_saas_mode = true`:

1. **Multi-tenancy** — Organizations/teams with admin dashboards
2. **Parental Controls** — Parents manage children's devices remotely
3. **Analytics Dashboard** — Usage reports per user/team
4. **Subscription Billing** — Stripe integration (plans: Free, Pro, Family, Enterprise)
5. **Remote Policy Push** — Admin sets blocking rules that sync to devices
6. **Compliance Reports** — Export focus data for workplace wellness programs

The `saas_module` feature folder is already scaffolded in V1 — it just has no UI connections. Enabling the flag will activate the router and dependency injector for SaaS services.

---

## Contributing

See [CONTRIBUTING.md](docs/CONTRIBUTING.md) for development guidelines.

## License

Proprietary — FocusShield © 2024. All rights reserved.
