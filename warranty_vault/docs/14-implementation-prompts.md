# 14 — Implementation Prompts for Your Coding Agent

Use these prompts one phase at a time. Ask the agent to inspect the existing code before editing and to summarize changed files.

## Master prompt
You are a senior Flutter engineer, product designer, and application architect. Build WarrantyVault, a premium Flutter app for managing purchase receipts, product documents, warranties, service history, and expiry reminders.

Follow the supplied documentation. Use Flutter/Dart, feature-first Clean Architecture, Riverpod, GoRouter, and Supabase. Create maintainable production-minded code, not a throwaway prototype.

Design direction: “Personal Ownership Journal.” Use warm neutral backgrounds, deep ink typography, restrained teal accent, elegant product/document cards, editorial hierarchy, deliberate whitespace, subtle motion, and excellent empty/loading/error states. It must not look like a generic AI-generated dashboard. Avoid random gradients, excessive glassmorphism, fake charts, glowing AI symbols, and repeated stat cards.

Rules:
1. Inspect repository and existing dependencies before changing anything.
2. Do not overwrite working code without explaining why.
3. Implement one phase at a time.
4. Keep widgets small and business logic testable.
5. Use design tokens; do not hardcode colors and spacing across screens.
6. Every screen must support loading, empty, error, and offline states where relevant.
7. Use secure Supabase RLS and private storage.
8. Never place service-role keys or server secrets in Flutter.
9. OCR results are suggestions and require user confirmation.
10. Do not claim notification delivery is guaranteed.
11. Add unit/widget/integration tests for each feature.
12. Run `dart format`, `flutter analyze`, and relevant tests after each phase.
13. Do not use fake data in production paths. Clearly isolate demo fixtures.
14. Do not add permissions that the feature does not require.

Begin by creating the architecture, app theme, navigation, and a working app shell. Then stop and report the files created, decisions made, commands run, and any blockers.

## Prompt 1 — Design system and app shell
Implement the WarrantyVault Flutter foundation: theme tokens, typography, spacing, reusable buttons/inputs/cards/status pills, responsive scaffold, bottom navigation, GoRouter, Riverpod setup, and polished splash/onboarding shell. Create light and dark themes. Include accessibility labels and 48dp touch targets. Do not build placeholder screens that look finished; use intentional loading/empty states.

## Prompt 2 — Authentication
Implement Supabase email sign-up, sign-in, sign-out, password reset, session restoration, route guards, profile creation, validation, and friendly error states. Keep auth secrets out of source control. Add tests.

## Prompt 3 — Product vault
Implement product entity, DTO, repository contract, Supabase repository, create/edit/detail/list screens, search, filters, sorting, and status calculation. Support partial records and “needs review.” Add database migration and RLS policies. Add tests for dates and ownership.

## Prompt 4 — Documents
Implement private document upload, metadata, progress, retry, preview, download, delete, file validation, and product association. Use short-lived signed URLs. Ensure the user can only access their own files. Add tests for failed and duplicate uploads.

## Prompt 5 — Notifications
Implement user-configurable reminder schedules, local notifications, FCM token registration, notification tap routing, backend reminder job contract, and deduplication. Reconcile schedules when expiry changes. Include denied-permission UX and in-app reminder list. Never put FCM server credentials in the app.

## Prompt 6 — Receipt OCR
Implement camera/file import, image preview, OCR extraction, confidence-aware suggestions, and review-before-save. Handle multiple dates safely. Do not infer a confirmed warranty expiry from ambiguous text. Provide manual entry fallback.

## Prompt 7 — Service history and export
Implement service/claim timeline, attachment support, CSV export of metadata, and secure document export. Add privacy-conscious sharing.

## Prompt 8 — Subscription
Implement free-tier limits and premium entitlements. Use Google Play Billing and Apple In-App Purchase as required. Verify purchases server-side, handle restore, grace periods, cancellation, refunds, and expiry. Never trust a client-side premium flag.

## Prompt 9 — QA and polish
Audit every route and interaction. Test small screens, large text, dark mode, offline behavior, permission denial, slow uploads, expired signed URLs, and backend errors. Remove dead controls and fake data. Fix all analyzer warnings and add missing tests.

## Prompt 10 — Pre-release security review
Review RLS, Storage policies, Edge Functions, secrets, logs, account deletion, export, upload validation, subscription verification, and privacy disclosures. Produce a threat checklist and fix findings before release.
