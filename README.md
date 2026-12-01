<div align="center">

# 🛡️ WarrantyVault

**Your purchases. Your warranties. One secure place.**

An offline-first, feature-rich Flutter application for tracking product purchases, warranty coverage, receipt scans (OCR), service history, and expiry reminders — backed by local SQLite (**Drift**) and edge cloud sync (**Cloudflare Workers + D1 + R2** / **Supabase**).

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/Riverpod-3.4-00A8E8?style=for-the-badge)](https://riverpod.dev)
[![Drift](https://img.shields.io/badge/Drift-SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white)](https://drift.simonbinder.eu)
[![Cloudflare Workers](https://img.shields.io/badge/Cloudflare-Workers%20%2B%20D1%20%2B%20R2-F38020?style=for-the-badge&logo=cloudflare&logoColor=white)](https://workers.cloudflare.com)

[Features](#-key-features) • [Screenshots](#-screenshots) • [Architecture](#-architecture) • [Quick Start](#-quick-start) • [Cloudflare Backend](#-cloudflare-d1--r2-setup) • [Testing](#-testing)

</div>

---

## ✨ Key Features

- **🔓 Zero-Login Offline Guest Mode** — Start immediately without creating an account. All records live safely in an offline-first **Drift (SQLite)** database, with seamless guest-to-account migration when you sign in later.
- **🔐 Authentication & Google Sign-In** — Supports Email/Password, Google Sign-In (`google_sign_in`), session restoration, and account deletion.
- **📸 Smart Receipt Scanner (OCR)** — On-device text recognition powered by **Google ML Kit** extracts merchant, purchase date, price, and product details with a review-before-save flow.
- **🏠 Home Dashboard** — Expiry spotlight, active/expiring/expired warranty metrics, and quick actions.
- **🗄️ Product Vault & Detail View** — Search, filter, sort, and inspect warranty status, attached documents, service timeline, and reminder schedules.
- **⏰ Intelligent Expiry Reminders** — Local scheduled notifications (`flutter_local_notifications` + timezone support) with deduplication and reconciliation.
- **🛠️ Service History Timeline** — Track repairs, claims, and maintenance events per product.
- **📄 Document Vault & Data Export** — Store receipts/warranty cards privately and export your entire vault as **CSV**, **JSON**, or **ZIP**.
- **🎨 Personal Ownership Journal Design** — Warm neutral surfaces, bundled **Inter** typography, restrained teal accent, and full **Light & Dark Mode** support.

---

## 📱 Screenshots

<div align="center">

| Onboarding | Home Dashboard | Product Vault |
| :---: | :---: | :---: |
| <img src="warranty_vault/screenshots/01_onboarding.png" width="240" alt="Onboarding" /> | <img src="warranty_vault/screenshots/03_home_dashboard.png" width="240" alt="Home Dashboard" /> | <img src="warranty_vault/screenshots/04_vault.png" width="240" alt="Product Vault" /> |

| Product Detail | Add Product Wizard | Dark Mode (Home & Vault) |
| :---: | :---: | :---: |
| <img src="warranty_vault/screenshots/05_product_detail.png" width="240" alt="Product Detail" /> | <img src="warranty_vault/screenshots/06_add_product.png" width="240" alt="Add Product" /> | <img src="warranty_vault/screenshots/08_home_dark.png" width="240" alt="Home Dark Mode" /> |

</div>

---

## 🏗️ Architecture

WarrantyVault follows a **feature-first Clean Architecture** with an **offline-first sync engine**:

```text
┌──────────────────────────────────────────────────────────┐
│                   Flutter Mobile App                     │
│  Riverpod 3.4 • GoRouter 18 • Drift (Local SQLite DB)    │
│  Google Sign-In • ML Kit OCR • Local Notifications       │
└───────────────────────────┬──────────────────────────────┘
                            │  Sync Engine (Pull / Push)
                            ▼
┌──────────────────────────────────────────────────────────┐
│              Cloudflare Edge / Cloud Backend             │
│  • Cloudflare Worker API  (/sync/pull, /sync/push)       │
│  • Cloudflare D1          (Edge SQLite Database)         │
│  • Cloudflare R2          (Receipt & Document Storage)   │
│  • Supabase               (Auth, RLS & Edge Functions)   │
└──────────────────────────────────────────────────────────┘
```

### Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | Flutter (`Dart >=3.13.0 <4.0.0`) |
| **State & Routing** | `flutter_riverpod`, `go_router` |
| **Local Database** | `drift`, `drift_flutter`, `sqlite3` |
| **Auth & Cloud** | `google_sign_in`, `supabase_flutter`, `firebase_messaging` |
| **OCR & Media** | `google_mlkit_text_recognition`, `camera`, `image_picker`, `file_picker` |
| **Notifications** | `flutter_local_notifications`, `timezone`, `flutter_timezone` |
| **Edge Backend** | Cloudflare Workers (TypeScript), Cloudflare D1, Cloudflare R2 |

---

## 📁 Repository Structure

```text
WarrantyVault/
├── warranty_vault/              # Flutter mobile application
│   ├── lib/
│   │   ├── app/                 # Router, theme tokens & app shell
│   │   ├── core/                # Config, Drift DB, sync engine, shared widgets
│   │   ├── features/            # Feature-first modules (auth, home, vault, scanner, etc.)
│   │   └── shared/              # Domain models & enums
│   ├── android/                 # Android native configuration (Gradle, Kotlin)
│   ├── supabase/                # SQL migrations, RLS policies & Edge Functions
│   ├── docs/                    # 16-file product & architecture specification
│   └── test/                    # Unit, widget & golden tests
└── cloudflare_backend/          # Cloudflare Worker + D1 + R2 sync API
    ├── src/index.ts             # /health, /sync/pull, /sync/push, /files/* endpoints
    ├── schema.sql               # D1 SQLite schema matching Drift tables
    └── wrangler.toml            # Wrangler D1 & R2 bindings
```

---

## 🚀 Quick Start

### 1. Run the Flutter App (Offline Guest Mode)

```bash
cd warranty_vault
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

> **Note:** Guest Mode works out of the box with zero backend configuration.

### 2. Environment Variables (Optional Cloud & Google Sign-In)

Copy the example environment file and configure your keys:

```bash
cp warranty_vault/.env.example warranty_vault/.env
```

Pass values via `--dart-define` or `.env`:
- `GOOGLE_CLIENT_ID` — Android/Web OAuth 2.0 Client ID from Google Cloud Console
- `SUPABASE_URL` & `SUPABASE_ANON_KEY` — Optional Supabase project credentials

---

## ☁️ Cloudflare D1 & R2 Setup

Deploy the edge sync backend in `cloudflare_backend/`:

```bash
cd cloudflare_backend
npm install

# 1. Authenticate with Cloudflare
npx wrangler login

# 2. Create the D1 database & copy the returned database_id into wrangler.toml
npx wrangler d1 create warranty-vault-db

# 3. Apply the schema
npx wrangler d1 execute warranty-vault-db --remote --file=./schema.sql

# 4. (Optional) Create R2 bucket for receipt/document uploads
npx wrangler r2 bucket create warranty-vault-files

# 5. Deploy the Worker
npx wrangler deploy
```

### Worker API Endpoints

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/health` | Service health check |
| `GET` | `/sync/pull?since=<ISO>` | Fetch updated products, documents, reminders, events & tombstones |
| `POST` | `/sync/push` | Push local offline changes to D1 |
| `PUT/GET` | `/files/*` | Upload and fetch receipt/warranty attachments in R2 |

---

## 🧪 Testing

Run unit, widget, and app-flow tests from `warranty_vault/`:

```bash
cd warranty_vault
flutter test
```

For full setup details (Supabase, Firebase Push Notifications, and In-App Purchases), see [`warranty_vault/SETUP_GUIDE.md`](warranty_vault/SETUP_GUIDE.md).
