> Files to read for this phase: `docs/kilo/parts/PART_05_data_model.md`, `docs/kilo/parts/PART_06_business_rules.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 8 — Banking & Accounting
**Read:** Part 5.6 (banks, cheques, loans), Part 6.3 (CONTRA, cheque rows, JOURNAL).

Tasks: bank accounts (opening balance, UPI id, "show on invoice"); cash & bank register per account; transfers (CONTRA); cheque list with clear/bounce actions; journal entry UI (balanced check, party lines); chart-of-accounts UI (tree; system accounts locked; add income/expense accounts); statement CSV import + reconciliation UI (suggest by amount and date ±3 days, manual match) ; loans with reducing-balance EMI schedule and EMI posting split into principal/interest.

**Acceptance**
- [ ] Received cheque → PENDING (Dr CHEQUES_IN_HAND/Cr Party) → clear → bank balance up; bounce restores party balance.
- [ ] Journal that does not balance is rejected with field errors.
- [ ] Trial balance still balances after all above.
- [ ] Loan schedule: principal parts sum to principal; last balance 0.00.
