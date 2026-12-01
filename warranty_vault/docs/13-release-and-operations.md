# 13 — Release and Operations

## Environments
- Development: local/test data.
- Staging: production-like configuration and test accounts.
- Production: real users and isolated secrets.

Never point development builds at production data by default.

## Store preparation
- App name and short/long description.
- App icon and feature graphic.
- Screenshots from real app screens.
- Privacy policy URL.
- Support email and website.
- Data safety / privacy disclosures.
- Age/content rating.
- Permission explanations.
- Subscription terms and pricing disclosures.
- Account deletion instructions and in-app deletion path.

## Monitoring
Track:
- Crash-free sessions.
- API error rate.
- Storage upload failures.
- Reminder job failures.
- Push send/response metrics.
- OCR failure/correction rate.
- Subscription webhook processing failures.

## Support
Create support categories:
- Login/account access.
- Missing document.
- Reminder not received.
- Incorrect product/warranty data.
- Subscription and refund.
- Privacy and deletion.

Never ask users to send passwords, OTPs, or full payment card details.

## Operational runbooks
### Reminder not received
1. Check app notification permission.
2. Check device token registration.
3. Check reminder preference and expiry date.
4. Check job status and deduplication key.
5. Check FCM response.
6. Explain OS delivery limitations and show in-app reminder.

### Document upload failed
1. Check connectivity.
2. Check file size and format.
3. Check storage policy and ownership.
4. Retry safely without creating duplicate records.
5. Preserve user's local file until confirmed success where feasible.
