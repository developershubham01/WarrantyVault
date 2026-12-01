# WarrantyVault — Setup Guide

From clone to a running app. Full cloud setup details live in
[`docs/15-environment-and-setup.md`](docs/15-environment-and-setup.md) and
[`supabase/README.md`](supabase/README.md).

## 1. Prerequisites

- Flutter stable ≥ 3.35 (`flutter --version`)
- Android SDK (emulator or device); Xcode 15+ on macOS for iOS
- A Supabase project (free tier works) — optional for guest mode

## 2. Install & run (guest mode, no backend needed)

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # drift codegen
flutter run
```

Guest mode lets you add products, documents (stored on-device), reminders and
service history with zero configuration. Cloud sync is simply dormant.

## 3. Connect your Supabase project

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY
```

Then apply the database migration (`supabase/`): `supabase db push` or paste
the two SQL files into the dashboard SQL editor. Details:
[`supabase/README.md`](supabase/README.md).

## 4. Push notifications (Firebase, optional)

1. Create a Firebase project; register the Android app with package id
   `app.warrantyvault.warranty_vault` and your iOS bundle id.
2. Follow the official FlutterFire step: `flutterfire configure` (generates
   `lib/firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist`).
3. Deploy `supabase/functions/send-expiry-reminders` and schedule it (cron).
4. The app degrades gracefully without Firebase — reminders still work via
   local notifications and the in-app Activity tab.

## 5. Store billing (Plus subscription)

1. Create subscriptions `wv_plus_monthly` (₹99) and `wv_plus_yearly` (₹799)
   in Play Console / App Store Connect (test prices — validate before launch).
2. Set `GOOGLE_SERVICE_ACCOUNT_JSON` etc. via `supabase secrets set`
   (see `supabase/README.md` §4). Deploy `verify-purchase`.
3. Test with store license testers; never trust the client-side flag.

## 6. Quality gates (run before every commit)

```bash
dart format .
flutter analyze      # 0 errors expected
flutter test         # unit + widget suites
```

## 7. Release builds

```bash
flutter build apk --release          # or:
flutter build appbundle --release
flutter build ipa                    # macOS + Xcode required
```

See `docs/13-release-and-operations.md` for the store checklist (privacy
policy URL, data safety form, screenshots, account-deletion disclosure).
