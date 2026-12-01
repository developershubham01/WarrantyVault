# 11 — Development Roadmap

## Phase 0: Validate
- Interview target users.
- Test name and value proposition.
- Create a landing page and waitlist.
- Confirm storage and OCR cost assumptions.

Deliverable: validated problem statement and MVP scope.

## Phase 1: Foundation
- Create Flutter project.
- Configure flavors: dev, staging, production.
- Add theme, typography, spacing, router, Riverpod.
- Configure Supabase project and migrations.
- Implement auth and profile.
- Add CI formatting and static analysis.

Deliverable: authenticated app shell.

## Phase 2: Core vault
- Product CRUD.
- Product categories.
- Search, filters, sorting.
- Product detail.
- Status calculation.
- Empty/loading/error states.

Deliverable: usable product inventory without documents.

## Phase 3: Documents
- File picker and camera capture.
- Preview, crop/rotate where needed.
- Private Supabase Storage upload.
- Document metadata and viewer.
- Retry and delete flows.

Deliverable: secure document vault.

## Phase 4: Reminders
- Reminder preferences.
- Local notification scheduling.
- FCM token registration.
- Backend scheduled job and deduplication.
- Notification settings and test flow.
- Expiry edit reconciliation.

Deliverable: reliable reminder experience with in-app fallback.

## Phase 5: OCR and service history
- OCR extraction.
- Review/confirm UI.
- Service event timeline.
- Export records.

Deliverable: productivity enhancements.

## Phase 6: Monetization
- Usage limits.
- Subscription screens.
- Store billing integration.
- Server-side receipt verification.
- Restore and entitlement sync.

Deliverable: production-ready paid tier.

## Phase 7: Release
- Accessibility and device QA.
- Privacy policy, terms, support.
- Store screenshots and listing.
- Crash reporting and analytics.
- Closed testing, staged rollout.

## Suggested MVP order
Auth → Product CRUD → Dashboard → Documents → Reminders → Search → Settings → OCR → Payments.

Do not build every advanced feature before testing the core value proposition.
