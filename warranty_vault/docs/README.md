# WarrantyVault

**Tagline:** Your purchases. Your warranties. One secure place.

WarrantyVault is a polished Flutter application for organizing purchase records, product details, warranty coverage, service history, and expiry reminders.

## Product promise
Users should be able to find proof of purchase and warranty details in seconds, without searching through email, paper files, or messaging apps.

## Platforms
- Android and iOS from one Flutter codebase.
- Optional web-based admin console in a later phase.

## Core user journey
1. Create an account or continue in guest/demo mode.
2. Add a product manually, scan a receipt, or upload a document.
3. Confirm product, purchase, warranty, and serial-number details.
4. Save the invoice/warranty files securely.
5. Receive reminders before warranty expiry.
6. Open the product record to view documents, service history, or claim notes.

## Documentation index
| File | Purpose |
|---|---|
| `01-product-requirements.md` | Vision, users, scope, requirements |
| `02-features-and-user-stories.md` | Feature breakdown and acceptance criteria |
| `03-information-architecture.md` | Navigation, screens, and flows |
| `04-ui-ux-design-system.md` | Visual identity and interaction rules |
| `05-flutter-architecture.md` | Code organization and dependencies |
| `06-database-and-supabase.md` | Schema, relationships, RLS, storage |
| `07-notifications-and-reminders.md` | Local and push reminder design |
| `08-document-scanning-and-ocr.md` | Camera, files, OCR, manual correction |
| `09-security-privacy-and-backups.md` | Data protection and privacy |
| `10-monetization-and-pricing.md` | Freemium and subscription model |
| `11-development-roadmap.md` | Phased implementation plan |
| `12-testing-and-quality.md` | Test strategy and QA checklist |
| `13-release-and-operations.md` | Store release, monitoring, support |
| `14-implementation-prompts.md` | Prompts for a coding agent |
| `15-environment-and-setup.md` | Local setup and environment variables |

## Product principles
- Design for clarity, trust, speed, and accessibility.
- No fake AI features or AI-generated-looking layouts.
- AI/OCR suggestions must be reviewable and editable.
- Never claim a warranty is valid based only on OCR; show user-confirmed dates and terms.
- Use least-privilege access and private document storage.
- Build the core experience before adding advanced automation.

## Definition of MVP
A user can create an account, add products, attach receipts, set warranty dates, see upcoming expiries, receive reminders, and securely access their records on another device.
