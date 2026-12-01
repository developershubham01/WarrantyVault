# Supabase backend — WarrantyVault

Everything the cloud side needs. Apply in order after creating a project at
[supabase.com](https://supabase.com/dashboard) (docs/15: separate projects
for development, staging, production).

## 1. Database

```bash
supabase link --project-ref <your-project-ref>
supabase db push          # applies supabase/migrations/*.sql in order
```

Or paste `migrations/0001_init_schema.sql` then `migrations/0002_rls_and_storage.sql`
into the dashboard SQL editor.

Result: 8 tables (profiles, products, documents, reminder_preferences,
device_tokens, service_events, notification_jobs, subscriptions), all indexes
from docs/06, `updated_at` triggers, auto-profile creation trigger, full RLS,
private storage buckets with ownership-scoped policies.

## 2. Auth

1. **Email**: enable Email provider (Settings → Authentication → Providers).
   For production set a custom SMTP sender.
2. **URL configuration** (Authentication → URL Configuration):
   - Site URL: your app deep-link host, e.g. `https://warrantyvault.app`
   - Redirect URLs must include the OAuth callback used by the app.
3. **Google OAuth (optional)**: enable the Google provider with your OAuth
   client id/secret. The app's "Continue with Google" button activates once
   configured — before that the button shows a friendly error.

## 3. Storage

Private buckets `product-documents`, `product-images`, `avatars` are created
by migration 0002 with policies enforcing
`(storage.foldername(name))[1] = auth.uid()`. Nothing to do manually.

## 4. Edge Functions

```bash
supabase functions deploy send-expiry-reminders
supabase functions deploy verify-purchase
supabase functions deploy delete-account

# Secrets — server-side only, never in the app:
supabase secrets set FCM_SERVER_KEY=...
supabase secrets set GOOGLE_SERVICE_ACCOUNT_JSON="$(cat service-account.json)"
supabase secrets set ANDROID_PACKAGE_NAME=app.warrantyvault.warranty_vault
supabase secrets set APPSTORE_SHARED_SECRET=...
```

### Reminder scheduling (docs/07)

The `send-expiry-reminders` function is invoked on a schedule. Easiest is
Supabase cron (dashboard → Database → Cron) every 15 minutes:

```sql
select cron.schedule(
  'send-expiry-reminders',
  '*/15 * * * *',
  $$ select net.http_post(
       url    := 'https://<project-ref>.supabase.co/functions/v1/send-expiry-reminders',
       headers:= jsonb_build_object(
         'Authorization', 'Bearer ' || <service-role-key-or-signed-token>
       )
     ) $$
);
```

A companion job (or an extension of the same function) is expected to
materialise `notification_jobs` rows from `reminder_preferences` + upcoming
`warranty_end_date`s. Keep the dedupe key format identical to the client:
`p:{product_id}:{days_before}:{expiry_date_iso}`.

## 5. Verifying RLS (docs/12 security tests)

Create two test accounts and run as each:

- [ ] User A cannot SELECT User B's products/documents (`403`/empty).
- [ ] User A cannot INSERT a row claiming User B's `user_id`.
- [ ] User A cannot read/write `subscriptions` (select-only policy).
- [ ] Storage: uploading to `other-user-uuid/…` path fails.
- [ ] Signed URLs expire after the configured 300 s.
- [ ] Unauthenticated requests to all tables return empty/401.

## 6. Server-side quota enforcement (recommended pre-launch)

Client-side free-tier limits (15 products, 1 GB) are enforced in the app.
For defense in depth, add a `BEFORE INSERT` trigger on `products` that
counts non-archived rows for the user and raises when the limit is exceeded
based on the `subscriptions` snapshot. Suggested for the hardening pass
before public launch (tracked in PROJECT_PROGRESS.md §5).
