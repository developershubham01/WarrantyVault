# WarrantyVault — Pre-release Security Review

Scope: docs/09 + docs/12 security requirements, verified against the code in
this repository. Items marked ⛔ require a deployed backend to execute.

## Threat checklist

| # | Threat / control | Where | Status |
|---|---|---|---|
| 1 | Service-role keys / payment secrets in app | grep `SUPABASE_SERVICE_ROLE`, `serverKey`, `sharedSecret` across `lib/` | ✅ none — client uses `--dart-define` public config only |
| 2 | RLS on every user-owned table | `supabase/migrations/0002` | ✅ policies per table; subscriptions read-only |
| 3 | Child-table cross-tenant inserts | `reminder_prefs_insert_own`, `service_events_insert_own` check parent ownership | ✅ |
| 4 | Storage bucket privacy | buckets `public = false`; path-prefix policies | ✅ |
| 5 | Storage path traversal | client builds paths from `uid/productId/documentId`; storage policy pins first segment to `auth.uid()` | ✅ |
| 6 | Signed URL lifetime | 300 s, requested per view (document_repository) | ✅ |
| 7 | Client cannot write entitlements | no insert/update policy on `subscriptions`; Edge Function writes with service role | ✅ |
| 8 | Receipt verification server-side | `supabase/functions/verify-purchase` (Play Subscriptions v2 + App Store verifyReceipt) | ✅ code; ⛔ live test with store sandbox |
| 9 | Account deletion | in-app flow → RPC `delete_user_data` (security definer) → Edge Function purges storage + auth user | ✅ code; ⛔ live test |
| 10 | Upload validation | MIME allow-list + extension + 25 MB cap (file_service) | ✅ client-side; add server-side size cap at gateway before launch |
| 11 | Sensitive data in notifications | payloads carry only `type`, `product_id`, `dedupe_key` (docs/07) | ✅ |
| 12 | OCR data leaving device | ML Kit on-device only; no upload of invoice text | ✅ |
| 13 | Local data at rest | Drift DB in app-private storage; secure storage for tokens (Supabase session) | ✅ |
| 14 | Session persistence | Supabase persistent session; sign-out wipes local DB (privacy policy) | ✅ |
| 15 | Rate limiting auth endpoints | Supabase built-in per-IP limits | ✅ (platform) |
| 16 | Crash/error logging contents | AnalyticsService logs event names only, redacts strings | ✅ |
| 17 | Deep links cannot leak tokens | routes carry ids only; URLs fetched on demand | ✅ |
| 18 | Backup guarantees | documented as "configure and test before promising" (docs/09) | ✅ docs |

## Pre-launch hardening backlog

1. ⛔ Execute RLS two-user tests on a real project (supabase/README.md §5).
2. Server-side quota enforcement trigger (products count / storage bytes).
3. Migrate Apple receipt path to App Store Server API (JWSTransactions).
4. FCM HTTP v1 API with OAuth instead of legacy server key.
5. Add Supabase Auth rate-limit review + custom SMTP for production.
6. Store-listing privacy disclosures (data safety form) with legal URLs.
