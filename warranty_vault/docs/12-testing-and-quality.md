# 12 — Testing and Quality

## Unit tests
- Warranty status calculation.
- Date boundary conditions.
- Reminder date generation.
- Reminder deduplication key.
- File validation.
- OCR field normalization.
- Subscription entitlement rules.
- Currency/date formatting.

## Widget tests
- Product card states.
- Empty vault.
- Add product form validation.
- Document upload progress/error.
- Reminder settings.
- Light/dark theme.
- Text scaling and accessibility labels.

## Integration tests
- Sign up and sign in.
- Create/edit/archive/delete product.
- Upload and open document.
- Change expiry and reschedule reminders.
- Search and filter.
- Sign out and sign in on another device.
- Account export and deletion.
- Subscription purchase/restore using sandbox accounts.

## Security tests
- User A cannot read User B's products.
- User A cannot read User B's document metadata.
- Signed URLs expire.
- Storage path traversal is blocked.
- Client cannot update subscription entitlements.
- Unauthenticated requests are rejected.
- Upload size and MIME validation works.

## Device matrix
- Small Android phone.
- Large Android phone.
- Recent iPhone.
- Older supported OS version.
- Light and dark mode.
- Large text settings.
- Poor network and offline.
- Notification permission denied.

## Release checklist
- [ ] No critical or high-severity bugs.
- [ ] RLS tests pass.
- [ ] Notification duplicate tests pass.
- [ ] No secrets in app bundle or repository.
- [ ] Privacy policy and terms published.
- [ ] Account deletion tested.
- [ ] Crash reporting verified.
- [ ] Store billing tested in sandbox.
- [ ] App icon and screenshots finalized.
- [ ] Backup restore procedure tested.
