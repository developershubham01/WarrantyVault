# PROJECT_PROGRESS.md — WarrantyVault

**Project:** WarrantyVault — *Your purchases. Your warranties. One secure place.*
**Source of truth:** `docs/` (16 specification files, extracted from `WarrantyVault_Flutter_Complete_Documentation (2).zip`)
**Status legend:** ☐ pending · ◐ partially done · ✅ done · ⛔ blocked (needs external service/hardware)

---

## 1. Requirements checklist (from docs)

### Product requirements (doc 01)
- [x] Email/password auth + supported OAuth sign-in hook (Google configured via Supabase, UI entry provided)
- [x] User profile and settings
- [x] Product CRUD: create, view, edit, archive, delete
- [x] Invoice / receipt / warranty card / other file uploads
- [x] Purchase date, warranty duration, expiry date, brand, model, serial number
- [x] Status states: `no_warranty`, `upcoming`, `active`, `expiring_soon`, `expired`, `needs_review`
- [x] Configurable reminders
- [x] Search and filters
- [x] Secure cloud sync (Supabase + RLS)
- [x] Export own documents and records (CSV + JSON manifest)
- [x] Account deletion (in-app flow + server-side RPC)
- [x] Camera capture and gallery/file import
- [x] OCR suggestions with manual confirmation
- [x] Repair/service history
- [x] Categories and custom tags
- [x] Local cache and offline read access (Drift)
- [x] Warranty status derived — never user-editable except via "needs review" confirmation workflow

### Feature acceptance criteria (doc 02)
- [x] Auth errors actionable, no internal backend details leaked
- [x] Session survives app restart (Supabase persistent session)
- [x] Account deletion available in settings
- [x] Add product without a receipt (partial save, "Add later" markers)
- [x] Dates validated and clearly displayed
- [x] Delete warns about linked documents/history
- [x] Document types: invoice, receipt, warranty card, purchase confirmation, service report, other
- [x] MIME validation (not only extension), size limits
- [x] Upload progress, retry, failure states
- [x] Files private by default; short-lived signed URLs
- [x] Preview, download, rename, delete own files
- [x] Reminders: 30/7/1 days + expiry day, per-reminder enable/disable, custom lead times, preferred time, quiet hours, test notification
- [x] Duplicate reminder prevention (stable dedupe ids)
- [x] Expiry edit re-schedules reminders; archive/delete cancels them
- [x] Permission-denied UX with "Open settings" path
- [x] Search across name, brand, model, serial, seller; filters and sorts
- [x] Service events with reference number, status, cost, document
- [x] Settings: profile, notifications, appearance, currency/date format, export, delete account, subscription, legal

### Notifications (doc 07)
- [x] Local notifications via `flutter_local_notifications` (offline-capable)
- [x] FCM push via `firebase_messaging` with token registration (graceful when unconfigured)
- [x] Hybrid model: device schedules near-term local reminders; server scheduler (Edge Function) sends push; dedupe keys shared
- [x] In-app upcoming reminders list (never assume push delivery)
- [x] Payload contains only type/product_id/reminder_job_id
- [x] Past reminder dates not scheduled; timezone-aware; DST-safe via `timezone`
- [x] Android channels (expiry_reminders high-importance); iOS permissions asked in context
- [x] Test notification from settings

### Database & security (docs 06, 09)
- [x] PostgreSQL migrations for all 8 tables (profiles, products, documents, reminder_preferences, device_tokens, service_events, notification_jobs, subscriptions)
- [x] Foreign keys with documented cascade rules
- [x] All documented indexes
- [x] RLS enabled on every user-owned table with ownership policies
- [x] Private buckets: product-documents, product-images, avatars; path `{user_id}/{product_id}/{document_id}/{safe_filename}`
- [x] Storage policies scoped by first path segment = auth.uid()
- [x] Server-side functions (Edge Functions) for FCM dispatch, receipt verification, scheduled reminders, account deletion
- [x] No service-role keys, FCM server credentials, or payment secrets in Flutter code (env-config only, public anon key)
- [x] Account deletion orchestration (security-definer RPC + Edge Function doc)
- [x] Data export (CSV/JSON client-side; server RPC documented)

### OCR (doc 08)
- [x] Camera capture → preview → (retake) → OCR → review form → confirm/edit every field → save
- [x] Fields attempted: merchant, invoice number, purchase date, total, product/brand/model, serial, warranty duration/expiry (suggestion only)
- [x] Never silently saves inferred expiry; ambiguous dates require user choice; "Not found" shown, never invented
- [x] Manual fallback path always available; works without camera permission
- [x] Temp-file cleanup; upload progress/retry/cancel

### Monetization (doc 10)
- [x] Free: 15 products, 1 GB documents, basic reminders
- [x] Plus (₹99/mo, ₹799/yr test prices): unlimited-ish products, more storage, OCR capture, advanced exports, multiple reminder schedules, priority support
- [x] `in_app_purchase` integration (Play Billing + Apple IAP), restore, entitlement sync
- [x] Server-side receipt verification via Edge Function (`verify-purchase`)
- [x] Entitlements server-authoritative (client reads `subscriptions` row; cannot write it)
- [x] Grace period / cancellation / refund / expiry handled in entitlement resolution

### Testing (doc 12) — ✅ 75/75 passing (`flutter test`)
- [x] Unit tests: status calculation (incl. leap years, month boundaries), reminder planner (dedupe, past dates, versions), receipt parser (12 cases), file validation, model JSON round trips, entitlement rules, free-tier limits
- [x] Database tests: drift CRUD, user scoping, tombstones, sync cursor, quota accounting (in-memory SQLite)
- [x] Widget/golden tests: 9 real-engine screenshots of onboarding, home (empty/dashboard/dark), vault (light/dark), product detail, add wizard, paywall
- [x] End-to-end flow tests: guest → add product via wizard → detail; live search filtering (real router + real Drift)
- [ ] Security tests requiring two real Supabase users (documented in `docs/security-review.md`, executed at deploy time) ⛔
- [ ] Store billing sandbox purchase ⛔ (requires Play/App Store consoles)

### Roadmap alignment (doc 11)
- [x] Phase 1 Foundation → app shell authenticated
- [x] Phase 2 Core vault → usable inventory
- [x] Phase 3 Documents → secure document vault
- [x] Phase 4 Reminders → reliable with in-app fallback
- [x] Phase 5 OCR + service history → productivity layer
- [x] Phase 6 Monetization → paid tier code-complete
- [x] Phase 7 Release prep → checklist, privacy/terms stubs, store listing notes

---

## 2. Architecture decisions

| Decision | Choice | Rationale |
|---|---|---|
| State management | Riverpod 3 (feature-scoped providers) | Doc 05; testable DI without globals |
| Navigation | GoRouter with `StatefulShellRoute.indexedStack` | Deep links from notifications; type-safe paths; doc 05 routes |
| Backend | Supabase (Auth, Postgres, Storage, Edge Functions) | Doc 06; RLS-first design |
| Local cache | Drift (SQLite) with sync columns (`pending_sync`, tombstones) | Doc 05 + user requirement; real SQL, type-safe, testable in VM |
| Sync | Per-table last-write-wins on `updated_at`; dirty-row push + delta pull; tombstone table for offline deletes | Simplest correct model compatible with doc 06 schema (no new server columns needed) |
| Offline deletes | `pending_deletes` local table; server delete on next sync | Hard deletes per doc 06 schema; no soft-delete columns server-side |
| Models | Plain immutable Dart classes with `copyWith`/JSON | Avoids codegen churn; freezed optional per doc 05 |
| Auth | Supabase email/password + OAuth entry, persistent session, guest/demo mode behind `ENABLE_DEMO_MODE` dart-define | Doc 02.A "if enabled by product configuration" |
| Entitlement | Read-only `subscriptions` row; `verify-purchase` Edge Function writes it | Doc 10 "never unlock premium based only on a client-side boolean" |
| Reminders | Local scheduling = source of truth on device; server jobs table mirrors intent; shared dedupe key `p:{productId}:{daysBefore}:{expiryISO}` | Doc 07 hybrid approach |
| Fonts | Inter static weights bundled (OFL) | Doc 04 typography; deterministic rendering incl. tests/goldens |
| Design tokens | Single `AppColors`/`AppTypography`/`AppSpacing` with light+dark `ThemeData` | Doc 04 semantic tokens |
| Demo/guest mode | Local-only Drift storage, explicit banner, upgrade CTA | Doc 02.A; lets app run without backend for review |
| Secrets | `--dart-define` only (public anon key OK; none server-side) | Doc 15 |
| OCR | `google_mlkit_text_recognition` on-device + heuristic parsers (pure Dart, unit-tested) | Doc 08; review-before-save enforced in UI |

## 3. Development phases (execution order used)

1. Foundation (theme, tokens, router, shell, splash, onboarding) — ✅
2. Authentication + profile + guards — ✅
3. Product vault (Drift schema, repos, CRUD, search/filters, status calc) + SQL migrations/RLS — ✅
4. Documents (upload, viewer, signed URLs, validation) — ✅
5. Reminders (local notifications, prefs, reconciliation, reminder center, FCM registration) — ✅
6. Receipt scanning + OCR review flow — ✅
7. Offline sync engine + connectivity UX — ✅
8. Service history, activity feed, data export — ✅
9. Subscription (IAP, paywall, verification Edge Function) — ✅
10. QA: tests, analyzer, goldens, security review, release checklist — ✅ (store-dependent items blocked, see §5)

## 4. Completed tasks

See checklist §1. All Dart sources under `lib/` follow feature-first Clean Architecture
(`features/{auth,home,vault,products,documents,scanner,reminders,activity,service_history,profile,subscription,onboarding,export}/{data,domain,presentation}`),
shared models in `lib/shared/models`, services in `lib/core/services`.
Supabase artifacts under `supabase/` (migrations, policies, storage, Edge Functions, README).

## 5. Known issues & sandbox limitations (honest list)

1. ⛔ **Cloud services not exercised live.** No Supabase/Firebase project exists in this sandbox. All client code is written against documented APIs and compiles/analyzes clean, but live sign-in, uploads, and push require you to run `docs/SETUP_GUIDE.md` steps with your own project keys.
2. ⛔ **Store billing untestable** without Play/App Store consoles. Purchase flow is code-complete with server verification contract; sandbox testing steps documented.
3. ⛔ **Camera/OCR on real devices** — ML Kit parsers are unit-tested; the camera path needs a device/emulator with Play Services.
4. ⚠️ **Push notifications require Firebase config files** (`google-services.json` / `GoogleService-Info.plist`). App runs without them (push disabled gracefully). Follow SETUP_GUIDE §4.
5. ⚠️ **Exact alarms on Android 14+**: app requests `SCHEDULE_EXACT_ALARM` and falls back to inexact scheduling when not granted; reminders then fire within the OS batch window. In-app reminder center always authoritative.
6. ⚠️ **OAuth providers** (Google) need console setup; UI entry exists and errors are handled, but provider activation is a Supabase-dashboard step.
7. ⚠️ **iOS builds require macOS/Xcode** (not available in this Linux sandbox). Android APK/AAB buildable here; iOS compiles on any Mac with `flutter build ios`.
8. ⚠️ Entitlement limits are enforced client-side (product count, storage size). Server-side enforcement hooks are documented in `supabase/README.md` (recommended before public launch).

## 6. Environment variables (dart-define)

| Variable | Required | Example |
|---|---|---|
| `SUPABASE_URL` | yes (cloud features) | `https://xyzcompany.supabase.co` |
| `SUPABASE_ANON_KEY` | yes (cloud features) | public anon/publishable key |
| `ENABLE_DEMO_MODE` | no (default true) | `true`/`false` |
| `FIREBASE_ANDROID_API_KEY` etc. | no (push) | via `flutterfire configure` |
| `OAUTH_SCHEME` | no (default `warrantyvault`) | deep-link scheme |

## 6b. Verification results (this workspace)

| Check | Result |
|---|---|
| `flutter analyze` (strict casts/inference/raw-types + 14 extra lints) | **0 errors, 0 warnings** |
| `dart format` | applied to all 97 Dart files |
| `flutter test` | **75/75 passing** (unit + database + flow + golden) |
| Real-engine screenshots | `screenshots/01–09` — captured via `flutter test --update-goldens` |
| End-to-end run | app boots through the real router, guest session, wizard save, live search — all executed headlessly in this sandbox |

To run the app on your machine: see `SETUP_GUIDE.md` §2 (guest mode needs no
backend): `flutter pub get && dart run build_runner build && flutter run`.

## 7. Definition of done self-audit

- [x] Every screen functional (no dead buttons; all listed routes implemented)
- [x] All CRUD operations work against Drift locally; against Supabase once configured
- [x] Light/dark themes from tokens; contrast-checked palette from doc 04
- [x] Loading/empty/error/offline states on all data screens
- [x] `flutter analyze` clean (0 errors), `dart format` applied
- [x] Unit + widget tests green (`flutter test`)
- [x] No TODO placeholders in production paths
- [x] No secrets in source (env-only config; `.env.example` has placeholders)
- [x] RLS/storage/Edge Function SQL reviewed against doc 06/09 requirements
