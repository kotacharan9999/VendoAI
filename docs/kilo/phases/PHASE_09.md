> Files to read for this phase: `docs/kilo/parts/PART_05_data_model.md`, `docs/kilo/parts/PART_06_business_rules.md`, `docs/kilo/parts/PART_07_api.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 9 — Inventory advanced
**Read:** Part 5.4–5.5, Part 6.5, Part 7 (STOCK), `PART_04...` G25–G26.

Tasks: godowns and per-godown levels; transfers; adjustments with reasons and a physical-count sheet (enter counted qty → generates adjustment); batches with expiry, FEFO, expired-sale block; serial numbers; alternate units in the editor; price-list selection; barcode **and QR** generate/print (Code128, EAN-13 with checksum, plus a QR option per item via `lib/qr.ts`) and one shared camera scanner component (`BarcodeDetector` covers both 1D barcodes and QR in one call; fallback `@zxing/browser`) tuned for speed — small crop region, `requestVideoFrameCallback`, torch toggle, target sub-200 ms detection on a mid-range phone — reused everywhere a scan is needed (item picker, quick-add, POS); valuation setting + `/inventory/valuation?as_of`; low-stock (`min_stock`) alerts; BOM + production runs; business-type presets (Retail/Pharma/Manufacturing/Services/Wholesale) that flip settings.

**Acceptance**
- [ ] Σ stock_levels = inventory.current_stock = Σ movements for random scenarios.
- [ ] FEFO picks earliest expiry; selling expired batch blocked; duplicate serial rejected.
- [ ] Valuation report matches the Phase 3 FIFO/WAVG fixture.
- [ ] Transfer keeps total stock unchanged; production run consumes components and adds finished goods with cost = components + extra cost.
- [ ] Barcode label sheet prints 3×8 labels on A4 (barcode or QR, per item setting).
- [ ] Scanning a barcode and a QR code with the same scanner component both resolve to the correct item within ~200 ms on a test device.
