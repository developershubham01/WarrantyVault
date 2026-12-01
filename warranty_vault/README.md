# WarrantyVault

**Your purchases. Your warranties. One secure place.**

A production-minded Flutter app for organizing purchase records, product
details, warranty coverage, service history and expiry reminders — built
feature-first with Clean Architecture, Riverpod, GoRouter, Supabase and an
offline-first Drift database.

Design direction: *Personal Ownership Journal* — warm neutral surfaces, deep
ink typography (bundled Inter), one restrained teal accent, editorial
hierarchy and honest empty/loading/error states (docs/04).

## Feature map

| Area | Where |
|---|---|
| Splash, onboarding, guest mode | `lib/features/onboarding/` |
| Auth (email, reset, session restore, guest→account migration) | `lib/features/auth/` |
| Home dashboard (expiry spotlight, metrics, quick actions) | `lib/features/home/` |
| Vault (search, filters, sort, product tiles) | `lib/features/vault/` |
| Product CRUD wizard (partial saves, free-tier gate) | `lib/features/products/` |
| Product detail (status, documents, reminders, timeline) | `lib/features/products/presentation/product_detail/` |
| Documents (private upload, signed URLs, viewer) | `lib/features/documents/` |
| Receipt scanning + OCR review (ML Kit, review-before-save) | `lib/features/scanner/` |
| Reminders (local scheduling, dedupe, reconciliation) | `lib/features/reminders/` |
| Activity / in-app reminder center | `lib/features/activity/` |
| Service history timeline | `lib/features/service_history/` |
| Export (CSV / JSON / ZIP) & account deletion | `lib/features/export/`, `lib/features/profile/` |
| Subscription (IAP + server verification) | `lib/features/subscription/` |
| Offline sync engine | `lib/core/database/sync/` |
| Design system (tokens, themes, widgets) | `lib/app/theme/`, `lib/core/widgets/` |
| Supabase schema, RLS, storage, Edge Functions | `supabase/` |
| Original 16-file specification | `docs/` |

## Quick start

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run                 # guest mode, no backend needed
```

Cloud mode + push + billing: see **SETUP_GUIDE.md**.

## Documentation index

- `docs/` — the 16 specification files this implementation follows
- `PROJECT_PROGRESS.md` — requirements checklist, decisions, known issues
- `SETUP_GUIDE.md` — environment, Supabase, Firebase, billing
- `docs/security-review.md` — threat checklist + hardening backlog
- `supabase/README.md` — migrations, RLS verification, Edge Functions
