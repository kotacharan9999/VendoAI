---
name: Validator.md
---
# VendoAI — Input Validation & Sanitization Rules

Concrete, field-level rules. The principle (validate everything server-side with Pydantic, never trust client-side checks alone) is `docs/SecurityGuidelines.md` §1 — this file is the rulebook those Pydantic schemas implement.

## Common field types
| Field kind | Rule |
|---|---|
| Money | `Decimal`, 2 dp, non-negative unless explicitly a signed adjustment; never accept a raw float |
| Quantity | `Decimal`, 3 dp, `> 0` on sale/purchase lines (adjustments may allow signed) |
| Percentage (tax/discount) | `Decimal`, 3 dp, `0 ≤ x ≤ 100` unless a specific field says otherwise |
| GSTIN | regex `^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$` **and** the checksum in `PART_06_business_rules.md` §6.2 |
| Phone (India) | 10 digits, optional `+91` prefix, stripped of spaces/dashes before storage |
| Email | standard RFC check via Pydantic's `EmailStr`; never trust it as a uniqueness key alone (case-fold before comparing) |
| Free text (name, notes, terms) | max length per field (party name ≤ 200, notes ≤ 2000, etc.); stored as-is, **escaped at render time** (PDF/print templates, assistant context) rather than stripped at input — stripping loses legitimate characters, escaping is what actually prevents injection |
| File upload | MIME sniffed from content not filename; images ≤ 2 MB (re-encoded via Pillow, strips embedded scripts/EXIF); import files ≤ 10 MB, parsed only with `openpyxl`/`csv` |
| Document/voucher number | ≤ 16 chars, alphanumeric plus `/` and `-` only, for GST document types |
| Barcode | numeric/alphanumeric per symbology (EAN-13 with checksum, Code128 free-form); QR payload length-capped before encoding |

## Where validation must live
Every Pydantic schema on every router. **Never** raw string-built SQL (`docs/SecurityGuidelines.md` §1 — grep-tested in CI). CSV/XLSX imports get a **dry-run** pass first (row-level errors shown, nothing committed) before the real commit (`PART_04_features_and_gaps.md` G9).

## What this file does not cover
Business-rule validation (credit limits, stock policy, period locks) — that's `PART_06_business_rules.md`, not a field-shape concern.
