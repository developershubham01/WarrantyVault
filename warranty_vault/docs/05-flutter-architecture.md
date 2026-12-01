# 05 — Flutter Architecture

## Architecture
Use feature-first Clean Architecture with Riverpod.

Layers:
- Presentation: screens, widgets, view models/providers.
- Domain: entities, repository contracts, use cases.
- Data: DTOs, Supabase clients, local data sources, repository implementations.

Keep business rules out of widgets. Widgets should render state and forward user actions.

## Suggested folder structure
```text
lib/
  main.dart
  app/
    app.dart
    router.dart
    theme/
      app_theme.dart
      app_colors.dart
      app_typography.dart
      app_spacing.dart
  core/
    config/
    errors/
    extensions/
    utils/
    widgets/
    services/
      notification_service.dart
      connectivity_service.dart
      file_service.dart
      analytics_service.dart
  features/
    auth/
      data/
      domain/
      presentation/
    onboarding/
    home/
    vault/
    products/
    documents/
    scanner/
    reminders/
    activity/
    service_history/
    profile/
    subscription/
  shared/
    models/
    widgets/
test/
integration_test/
```

## Recommended packages
Pin compatible versions during implementation and commit `pubspec.lock`.
- `flutter_riverpod` — state management.
- `go_router` — declarative routing.
- `supabase_flutter` — backend.
- `freezed` and `json_serializable` — immutable models and serialization (optional).
- `intl` — date and currency formatting.
- `image_picker` or `camera` — image capture.
- `file_picker` — document selection.
- `google_mlkit_text_recognition` — OCR.
- `flutter_local_notifications` — local reminders.
- `firebase_messaging` — push notifications.
- `flutter_secure_storage` — secure local secrets.
- `drift` or `isar` — local cache (choose one).
- `connectivity_plus` — network state.
- `cached_network_image` — image caching.
- `share_plus` — share/export.
- `permission_handler` — permission status and settings handoff.
- `flutter_image_compress` — optional image optimization.
- `path_provider` — temporary/local file paths.

## Routing
Suggested routes:
```text
/splash
/onboarding
/auth/sign-in
/auth/sign-up
/home
/vault
/products/new
/products/:id
/products/:id/edit
/documents/:id
/scanner
/activity
/settings
/settings/notifications
/settings/subscription
/settings/privacy
```

Use route guards for authenticated areas. Do not put sensitive document URLs or tokens in route parameters.

## State management
- Use feature-scoped providers.
- Keep server state and UI state separate.
- Invalidate/refetch product and dashboard providers after mutations.
- Model loading, data, empty, offline, and error states explicitly.
- Avoid one global provider holding the entire app.

## Error handling
Create typed failures:
- AuthFailure
- ValidationFailure
- NetworkFailure
- StorageFailure
- PermissionFailure
- SubscriptionFailure
- UnknownFailure

Show user-friendly messages. Log technical details only to a privacy-reviewed crash/error system.

## Coding standards
- Null safety everywhere.
- No business logic in build methods.
- Extract reusable components only when patterns repeat.
- Avoid giant files and generic “common” folders.
- Use constants/tokens for design values.
- Add tests for date/status calculations and reminder scheduling.
- Use dependency injection through providers.
