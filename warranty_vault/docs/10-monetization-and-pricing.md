# 10 — Monetization and Pricing

## Suggested launch model
Start with a useful free plan. Validate retention and willingness to pay before introducing complex tiers.

### Free
- Up to 15 products.
- Up to 1 GB document storage (subject to actual infrastructure economics).
- Basic warranty reminders.
- Manual product entry.
- Basic search and filters.

### Plus — test price: ₹99/month or ₹799/year
- Higher product limit or unlimited products subject to fair-use policy.
- More storage.
- OCR-assisted receipt capture.
- Advanced exports.
- Multiple reminder schedules.
- Priority support.

### Family — future plan
- Shared household vault.
- Multiple members with role-based access.
- Shared product/service records.
- Storage allocation controls.

Prices are hypotheses, not validated market prices. Test with interviews and a landing page before committing.

## Revenue streams
1. Individual subscriptions.
2. Family plan.
3. Small-office equipment vault (future B2B).
4. Optional one-time storage expansion only if supportable.

Avoid ads inside document and warranty workflows; they undermine trust.

## Subscription implementation
- Use Google Play Billing for Android digital subscriptions and Apple In-App Purchase for iOS digital features where required by store policy.
- Verify purchases server-side.
- Process platform notifications/webhooks.
- Restore purchases.
- Handle grace period, billing retry, cancellation, refund, and expiration.
- Keep entitlements server-authoritative.
- Do not unlock premium based only on a client-side boolean.

## Unit economics
Track:
- Storage cost per active user.
- OCR cost per scan.
- Push/edge function cost.
- Subscription platform fees.
- Support cost.
- Free-to-paid conversion and churn.

## Validation before coding payments
Interview 15–25 likely users. Ask what they currently do with receipts, how often they need warranty details, and whether reminders/storage are valuable enough to pay for. Avoid leading questions.
