# 07 — Notifications and Reminders

## Goals
Remind users early enough to act, without spamming them or promising delivery the operating system cannot guarantee.

## Notification types
- Warranty expires in 30 days.
- Warranty expires in 7 days.
- Warranty expires tomorrow.
- Warranty expires today.
- Reminder scheduling issue (in-app, not repeated push).
- Optional service follow-up.

## Architecture
### Local notifications
Use `flutter_local_notifications` for reminders scheduled on the device. This supports offline scheduling but is subject to OS permission, battery, and platform scheduling behavior.

### Push notifications
Use Firebase Cloud Messaging for cross-device/server-triggered messages. Store device tokens securely and refresh them when Firebase issues a new token.

### Reliable hybrid approach
- Backend stores reminder preferences and calculates intended reminder jobs.
- Device schedules local notifications for near-term reminders when app syncs.
- Backend scheduler sends push notifications when server-side delivery is required.
- Use a unique deduplication key to avoid duplicate reminders.
- Reconcile scheduled reminders after login, app update, date change, expiry edit, or device-token refresh.

Do not assume push delivery is guaranteed. Provide an in-app upcoming reminders list.

## Default schedule
Offer 30, 7, and 1 day before expiry. Let users change these values and disable individual reminders.

## Permission strategy
1. Explain the benefit in context.
2. Ask permission after the user creates their first warranty or enables reminders.
3. If denied, keep reminders visible in-app.
4. Provide an “Open notification settings” action.
5. Avoid repeatedly prompting after denial.

## Notification payload
Use minimal content:
- `type`: `warranty_expiry`
- `product_id`: UUID
- `reminder_job_id`: UUID

Do not include serial numbers, invoice contents, or other sensitive details in push payloads. Fetch authorized product details after app opens.

## Scheduling rules
- Reminder date = warranty end date minus days-before value.
- Respect selected local notification time and timezone.
- If reminder date is in the past, do not schedule it.
- If warranty date changes, cancel old schedules and create new ones.
- If product is archived/deleted, cancel its reminders.
- Ensure one reminder per product, lead time, and schedule version.
- Handle app reinstall and token refresh through backend reconciliation.

## Test matrix
- Permission granted / denied / provisional where supported.
- App foreground / background / terminated.
- Device reboot.
- Timezone change.
- Date changed by user.
- Product expiry edited.
- Product deleted.
- Duplicate FCM token.
- Multiple devices on one account.
- Offline device returning online.
