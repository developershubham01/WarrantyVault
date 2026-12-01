# 01 — Product Requirements

## 1. Vision
Make WarrantyVault the trusted personal vault for product ownership records: receipts, invoices, warranty terms, serial numbers, repairs, and reminders.

## 2. Problem
People lose paper invoices, forget warranty expiry dates, cannot find serial numbers during service calls, and have no consolidated view of products they own.

## 3. Target users
- Individuals and families managing appliances and electronics.
- Students and renters managing laptops, phones, and household items.
- Small offices tracking equipment.
- People who frequently buy products online or offline.

## 4. Jobs to be done
- “When a product stops working, help me find its invoice and warranty details quickly.”
- “Remind me before coverage expires.”
- “Help me remember model and serial numbers.”
- “Keep repair and claim information with the product.”

## 5. Product goals
1. Add a product in under 60 seconds when details are known.
2. Make the next upcoming warranty expiry visible immediately.
3. Make document retrieval possible in two or three taps.
4. Keep reminders reliable and configurable.
5. Make privacy and data ownership understandable.

## 6. Non-goals for MVP
- Verifying manufacturer warranty validity automatically.
- Filing claims directly with every manufacturer.
- Marketplace or product shopping.
- Predicting product failure.
- Automatically reading private email inboxes.
- Storing payment card details.

## 7. MVP requirements
### Must have
- Email/password authentication and supported OAuth sign-in.
- User profile and settings.
- Create, view, edit, archive, and delete product records.
- Upload invoice, receipt, warranty card, and other files.
- Purchase date, warranty duration, expiry date, brand, model, serial number.
- Upcoming, active, expired, and no-warranty states.
- Configurable reminders.
- Search and filters.
- Secure cloud sync.
- Export/download a user's own documents and records.
- Account deletion.

### Should have
- Camera capture and gallery/file import.
- OCR suggestions with manual confirmation.
- Repair/service history.
- Categories and custom tags.
- Local cache and offline read access to recently synced records.

### Could have
- Family/shared vault.
- Household inventory value.
- CSV/PDF export.
- Multiple reminder profiles.
- Manufacturer support links.

## 8. Product status rules
- `no_warranty`: no warranty date or coverage entered.
- `upcoming`: warranty starts in the future.
- `active`: current date is within confirmed coverage dates.
- `expiring_soon`: active and within the user's configured warning window.
- `expired`: current date is after the confirmed expiry date.
- `needs_review`: dates are incomplete, contradictory, or unconfirmed.

Do not calculate coverage from purchase date unless the user confirms the warranty duration and applicable terms. Store date-only values consistently and define timezone behavior.

## 9. Success metrics
- Activation: percentage adding a first product within first session.
- Time to first product.
- Percentage of products with at least one document.
- Reminder opt-in rate.
- 30-day active users.
- Free-to-paid conversion.
- Document upload failure rate.
- Reminder delivery and scheduling success.

## 10. Risks
- Users may upload sensitive documents: minimize collection and secure storage.
- OCR may misread dates or serial numbers: require confirmation.
- Notification permissions may be denied: show in-app reminder status and settings guidance.
- Subscription rules differ by platform: use platform billing policies.
- Warranty terms differ by manufacturer and jurisdiction: present records as user-managed information, not legal verification.
