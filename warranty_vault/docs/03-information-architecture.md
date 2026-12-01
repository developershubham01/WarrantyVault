# 03 — Information Architecture

## Primary navigation
Use a four-item bottom navigation:
1. Home
2. Vault
3. Add (prominent central action, opens add flow)
4. Activity
5. Profile

On compact devices, use four destinations with Add as a floating action button to avoid overcrowding.

## Screen inventory

### Onboarding
- Splash / brand reveal
- Welcome
- Value proposition slides (optional, skippable)
- Sign in / create account
- Notification education screen
- Permission request only after user understands the benefit

### Home
- Personalized greeting
- Summary: total products, active warranties, expiring soon
- “Next expiry” hero card
- Upcoming expiry timeline
- Recently added products
- Quick actions: scan receipt, add product, upload document
- Empty state with a clear first-product action

### Vault
- Search field
- Filter chips
- Sort control
- Product list/grid toggle only if it improves usability
- Product card with thumbnail, name, brand, status, expiry date
- Empty and no-results states

### Add product flow
Step 1: Choose method — manual, scan receipt, upload document.
Step 2: Product details.
Step 3: Purchase details.
Step 4: Warranty details.
Step 5: Attach documents.
Step 6: Review and save.

Allow save with partial information; mark incomplete fields as “Add later”.

### Product detail
- Product hero: image, name, brand/model
- Warranty status and expiry date
- Primary action: view invoice
- Details section
- Documents section
- Reminder schedule
- Service history timeline
- Edit / archive / delete actions

### Document viewer
- Preview
- File name and type
- Related product
- Download/share via platform share sheet
- Rename/delete

### Activity
- Upcoming reminders
- Recently added records
- Document upload events
- Service updates
- Filter by activity type

### Profile/settings
- Profile and account
- Subscription
- Notification settings
- Appearance
- Export data
- Security/privacy
- Help, feedback, legal pages

## Main flows
### Add manually
Home → Add → Manual → Product details → Warranty → Documents (optional) → Review → Save → Product detail.

### Scan receipt
Home → Scan → Camera capture → Crop/rotate → OCR suggestions → User confirms fields → Save.

### Handle reminder
Push notification → Product detail → View invoice / contact service provider / add service record.

### Search
Vault → Search → Results → Product detail → Document preview.

## UX states required on every screen
- Initial loading
- Content loaded
- Empty state
- Error state with retry
- Offline state
- Permission denied state (where relevant)
- Skeleton loading where useful
