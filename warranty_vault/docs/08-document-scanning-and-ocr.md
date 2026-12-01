# 08 — Document Scanning and OCR

## User experience
1. User chooses Scan receipt or Upload file.
2. Camera/file picker opens with a clear explanation.
3. User captures/imports the document.
4. App previews the page and allows crop/rotate/retake.
5. OCR extracts suggestions.
6. App shows a review form with source text and confidence cues where available.
7. User confirms or edits every important field.
8. App uploads the original document and saves confirmed metadata.

## OCR fields to attempt
- Merchant/store name
- Invoice number
- Purchase date
- Total amount
- Product/brand/model
- Serial number (when printed)
- Warranty duration or expiry date (only as a suggestion)

## Critical safeguards
- OCR output is untrusted and may be incorrect.
- Never silently save an inferred expiry date as confirmed.
- Distinguish purchase date from invoice date and warranty start date.
- If OCR detects multiple dates, ask the user to choose.
- Show “Not found” rather than inventing values.
- Do not claim to understand full warranty terms unless a future, validated feature actually does so.

## File handling
- Validate size, MIME type, and extension.
- Use temporary files for image processing.
- Compress images carefully without making text unreadable.
- Preserve original document when user requests it.
- Upload to private storage.
- Delete temporary files after successful upload or cancellation.
- Show progress, retry, and cancellation.

## Manual fallback
Every scanned workflow must have a “Enter details manually” path. The user must be able to add a product without camera permission.
