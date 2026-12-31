> Files to read for this phase: `docs/kilo/parts/PART_04_features_and_gaps.md`, `docs/kilo/parts/PART_05_data_model.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 13 — Extras (do in order; stop any time)
**Read:** Part 4.2 rows marked P2, Part 5.7.

Loyalty earn/redeem · campaigns with `wa.me` batch list · smart-ad poster generator (canvas) · online store (`/store`, public `/s/[slug]`, orders inbox → sale order → invoice) · OCR bill scan → **draft** bill (Tesseract.js in the browser; user must review) · multi-currency · custom-field designer · recurring templates + GitHub Actions cron job endpoint · payment reminders digest · language scaffold (English + string extraction) · **offline draft queue** (IndexedDB outbox, `Idempotency-Key`, conflict list; server remains authoritative) · Web Serial weighing scale · Help page (support links, tutorials, feedback form).
**Acceptance:** each feature has tests, permissions, audit, loading/empty/error states; store orders never touch stock until converted; offline queue replays exactly once (duplicate replay returns the original response).
