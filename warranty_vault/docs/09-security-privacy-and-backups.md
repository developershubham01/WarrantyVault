# 09 — Security, Privacy, and Backups

## Security principles
- Collect only information required for the product.
- Use Supabase Auth and Row Level Security.
- Keep documents in private storage buckets.
- Never embed service-role keys or server secrets in the app.
- Use HTTPS/TLS for all network requests.
- Use short-lived signed URLs for document access.
- Store only necessary tokens in secure platform storage.
- Validate uploads server-side.
- Rate-limit sensitive endpoints.
- Log security events without logging document contents or secrets.

## Personal data
Invoices may contain names, addresses, phone numbers, order IDs, and other personal details. Treat all uploaded files as sensitive.

## Account deletion
Provide an in-app account deletion flow:
1. Explain what will be deleted.
2. Re-authenticate if required.
3. Mark deletion request.
4. Delete user-owned database records and storage objects using trusted server-side orchestration.
5. Revoke device tokens and sessions.
6. Record completion without retaining unnecessary personal data.
7. Explain any legally required retention, if applicable.

## Data export
Allow users to export product metadata in CSV/JSON and download their documents. Verify ownership and package files securely.

## Backups and recovery
- Configure Supabase database backups according to plan and business needs.
- Define recovery point and recovery time objectives before launch.
- Test restoration, not just backup creation.
- Keep storage retention and deletion policies documented.
- Do not promise a backup guarantee unless it is actually configured and tested.

## Privacy UX
- Explain why camera, photo, and notification permissions are requested.
- Do not request contacts, location, microphone, or unrelated permissions.
- Provide privacy policy and support contact.
- Explain OCR processing location and any third-party processor before sending document data.
- Avoid sending invoice text to analytics/crash tools.
