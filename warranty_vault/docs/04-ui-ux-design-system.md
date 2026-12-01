# 04 — UI/UX Design System

## Design direction: “Personal Ownership Journal”
Create a premium utility app that feels like a carefully crafted finance/productivity app, not a generic dashboard kit.

### Visual principles
- Calm, confident, editorial, tactile.
- Strong typographic hierarchy.
- Warm neutral surfaces with deep ink text.
- One distinctive accent color used with restraint.
- Product photography and document thumbnails provide visual variety.
- Generous but efficient spacing.
- Clear information density: dates and status must be easy to scan.
- Motion is purposeful, short, and subtle.

### Suggested palette
| Token | Light | Dark |
|---|---|---|
| Background | `#F6F5F1` | `#111416` |
| Surface | `#FFFFFF` | `#1A2023` |
| Surface muted | `#ECEBE5` | `#242C30` |
| Text primary | `#172126` | `#F2F4F1` |
| Text secondary | `#667176` | `#A8B1B2` |
| Accent | `#176B62` | `#73C9B5` |
| Accent soft | `#DDEDE8` | `#203D38` |
| Warning | `#B8752D` | `#E8B36E` |
| Danger | `#B94B4B` | `#F08C87` |
| Border | `#E2E1DA` | `#30393C` |

Use semantic tokens rather than hardcoding colors in widgets. Validate contrast for all text and controls.

### Typography
- Use a modern, highly legible family such as Inter or Manrope.
- Display: 28–34 px, semibold.
- Screen title: 24–28 px, semibold.
- Section title: 16–18 px, semibold.
- Body: 14–16 px, regular.
- Caption: 12–13 px.
- Numeric dates and prices should use tabular figures where available.

### Shape and spacing
- 4 px base spacing scale: 4, 8, 12, 16, 20, 24, 32.
- Cards: 18–24 px radius.
- Inputs: 14–16 px radius.
- Buttons: 14–18 px radius; minimum 48 px height.
- Use subtle borders; avoid excessive shadows and floating glass panels.

### Signature components
1. **Expiry spotlight:** a large calm card showing the next expiry and days remaining.
2. **Warranty status pill:** Active, Expiring soon, Expired, No warranty, Needs review.
3. **Product tile:** image/monogram, title, brand/model, expiry.
4. **Document strip:** invoice/warranty thumbnails with file type labels.
5. **Timeline row:** purchase, reminder, repair, claim events.
6. **Add method sheet:** Manual entry, Scan receipt, Upload file.
7. **Empty-state illustration:** simple custom line illustration, not stock AI art.

### Home screen composition
- Top: small brand mark + greeting + profile avatar.
- Hero: “Your next warranty expiry” with date and product.
- Compact metrics: Active / Expiring / Total.
- Upcoming list: 2–3 products.
- Recently added: horizontal product cards.
- Floating Add action.

### Product card rules
- Show expiry date in human-readable form.
- Do not rely on color alone to communicate status.
- Use icon + text label.
- Avoid giant gradients, excessive badges, and repetitive identical cards.

### Motion
- Page transitions: 180–260 ms.
- Button press: subtle scale/opacity feedback.
- Add flow: smooth step transition with progress.
- Save: clear success confirmation and optional undo for reversible actions.
- Respect reduced-motion preferences.

### Accessibility
- Support screen readers with semantic labels.
- Minimum 48×48 dp touch targets.
- Scalable text.
- Sufficient contrast.
- Do not encode status using color alone.
- Support system light/dark themes.

### Avoid “AI-looking” design
- No random gradients on every card.
- No oversized glowing AI icons.
- No generic dashboard with 12 identical stat cards.
- No fake charts with meaningless data.
- No decorative glassmorphism that reduces readability.
- Use real product/document content and realistic empty states.
- Make every visual element explain or support a task.
