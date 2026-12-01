# 02 — Features and User Stories

## A. Onboarding and account
- As a new user, I can understand the app's value before registering.
- I can sign up, sign in, reset my password, and sign out.
- I can choose notification preferences during onboarding without being forced to grant permission immediately.
- I can use a limited demo mode if enabled by product configuration.

Acceptance:
- Auth errors are actionable and do not expose internal backend details.
- Session survives app restart.
- Account deletion is available in settings and follows the documented deletion workflow.

## B. Product vault
Fields:
- Product name (required)
- Category
- Brand
- Model number
- Serial number
- Purchase date
- Purchase price and currency (optional)
- Seller/store (optional)
- Warranty start date
- Warranty end date
- Warranty provider/type (manufacturer, seller, extended, other)
- Notes
- Product image (optional)
- Status (derived, not user-editable except needs-review workflow)

Acceptance:
- Users can add without a receipt.
- Users can edit any non-system field.
- Dates are validated and clearly displayed.
- Deleting a product warns that linked documents and history may also be deleted or detached according to the retention policy.

## C. Documents
Supported types:
- Invoice / bill
- Receipt
- Warranty card
- Purchase confirmation
- Service report
- Other

Supported formats:
- PDF, JPG, JPEG, PNG, HEIC where supported by platform tooling.
- Enforce configurable file-size limits and validate MIME type, not only filename extension.

Acceptance:
- Upload progress, retry, and failure states are visible.
- Files are private by default.
- Users can preview, download, rename, and delete their own files.
- Signed download URLs are short-lived.

## D. Reminders
Default suggested schedule:
- 30 days before expiry
- 7 days before expiry
- 1 day before expiry
- On expiry date (optional)

Users can:
- Enable/disable each reminder.
- Choose custom lead times.
- Select preferred notification time.
- Configure quiet hours.
- Receive a test notification.

Acceptance:
- Duplicate reminders are prevented.
- Editing an expiry date recalculates pending reminders.
- Deleting or archiving a product cancels its pending reminders.
- If notification permission is denied, show a clear settings path and in-app alert.

## E. Search and filters
Search product name, brand, model, serial number, and seller.
Filters: all, active, expiring soon, expired, no warranty, category.
Sort: recently added, name, expiry date, purchase date.

## F. Repair and claim timeline
A product can have multiple service events:
- Date
- Service centre
- Issue description
- Claim/reference number
- Status
- Cost
- Notes
- Supporting document

## G. Settings
- Profile
- Notification preferences
- Appearance: system/light/dark
- Currency and date format
- Privacy and security
- Export my data
- Delete account
- Subscription management
- Help and feedback
- Terms and privacy policy

## H. Premium feature candidates
- More document storage.
- Unlimited products.
- Family vault and sharing.
- Advanced exports.
- Multiple reminder schedules.
- Warranty and service history reports.

Do not artificially degrade core safety/reliability features to force an upgrade. Always communicate limits before a user reaches them.
