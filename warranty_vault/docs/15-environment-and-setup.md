# 15 — Environment and Local Setup

## Prerequisites
- Flutter stable SDK.
- Dart SDK bundled with Flutter.
- Android Studio or VS Code.
- Android SDK and emulator; Xcode on macOS for iOS builds.
- Supabase project.
- Firebase project for FCM.
- Git.

## Create project
```bash
flutter create warranty_vault
cd warranty_vault
```

Add packages after checking current compatibility:
```bash
flutter pub add flutter_riverpod go_router supabase_flutter intl
flutter pub add image_picker file_picker flutter_local_notifications
flutter pub add firebase_core firebase_messaging flutter_secure_storage
flutter pub add permission_handler connectivity_plus path_provider share_plus
```

Add OCR and local database packages when their phases begin:
```bash
flutter pub add google_mlkit_text_recognition
flutter pub add drift
flutter pub add dev:build_runner dev:drift_dev
```

## Environment configuration
Use `--dart-define` or a secure build-time configuration system for public client configuration. Supabase anon/publishable keys are designed for client use only when RLS is correctly configured. Never include service-role keys.

Example:
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY
```

Read values in Dart:
```dart
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
```

Validate required values at startup and fail with a clear developer-facing configuration error.

## Supabase setup
1. Create separate development, staging, and production projects.
2. Apply SQL migrations from version control.
3. Enable RLS on all user-owned tables.
4. Create private storage buckets.
5. Add storage policies scoped to authenticated user paths.
6. Configure Auth redirect URLs.
7. Configure Edge Functions and secrets outside the mobile app.
8. Test policies using two separate user accounts.

## Firebase setup
1. Create Firebase project.
2. Register Android and iOS app identifiers.
3. Add platform configuration files using official Firebase Flutter setup.
4. Initialize Firebase before FCM use.
5. Configure notification channels on Android.
6. Configure APNs credentials for iOS push notifications.
7. Test foreground, background, and terminated notification flows.

## Git hygiene
Commit:
- Source code.
- SQL migrations.
- Documentation.
- Dependency lockfile.
- Example environment template with placeholders.

Do not commit:
- Service-role keys.
- FCM server credentials.
- Payment secrets.
- Real user documents.
- Production signing keys.

## Useful commands
```bash
dart format .
flutter analyze
flutter test
flutter test integration_test
flutter run
flutter build apk --release
flutter build appbundle --release
```

iOS release builds require macOS and Xcode.
