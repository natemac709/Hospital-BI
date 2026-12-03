# Validation Checklist — Hospital BI SQL Pack (v0.1)

> **Status:** Unverified / Pending Sign-Off. Checkboxes below reflect planned validation criteria and should only be checked once executed against `hospital.db` and `/queries`.

## Import Checks
- [ ] `admissions` row count matches `/data/admissions.csv`
- [ ] `diag` row count matches `/data/diag.csv`
- [ ] `ed_visits` row count matches `/data/ed_visits.csv`
- [ ] `providers` row count matches `/data/providers.csv`
- [ ] Key fields parsed as expected (dates/timestamps, numeric durations, flags, and text)

## Logic Checks

### Length of Stay (LOS)
- [ ] Exclude rows where `discharge_dt IS NULL`
- [ ] Hand-check 3 admissions: `LOS = discharge_dt - admit_dt` (days)

### Readmissions (30-Day)
- [ ] Confirm at least one patient has multiple admissions
- [ ] Query returns only readmissions within 30 days after prior discharge
- [ ] Spot-check 2 patients for correctness

### ED Metrics
- [ ] LWBS rate between 0%–10% across days; no single day >15%
- [ ] Door-to-doc average ~10–60 minutes; P90 > average
- [ ] Flag/inspect extreme outliers if present (document whether retained or excluded)

### Payer Mix
- [ ] Medicaid + Medicare ≈ 70%–85% (safety-net profile)
- [ ] Commercial + Self-pay ≈ 15%–30%

### Discharge Disposition
- [ ] Home ≈ 70%–85%; SNF 5%–10%; Transfer 5%–12%; Expired 1%–3%

### Equity Slice (Aggregate Only)
- [ ] `ward` and `race_ethnicity` distributions look plausible
- [ ] Average `door_to_doc_min` by `ward` or `race_ethnicity` shows small/moderate variation; investigate extremes *(confirm join/approximation logic between `ed_visits` and `admissions`, since no direct FK exists in v0.1)*

## Null Handling
- [ ] LOS and readmission queries exclude `NULL` `discharge_dt`
- [ ] `COALESCE` or `WHERE` clauses prevent `NULL` math or division-by-zero errors

## Performance & Artifact Sanity
- [ ] Queries run under ~1s on SQLite (`hospital.db`)
- [ ] Confirm exported KPI CSVs/screenshots in `/data` and `/artifacts` match current query outputs and are referenced accurately in `README.md`

## Sign-Offs (Initials / Date)
- Data imported correctly: `____ / ____`
- KPIs validated: `____ / ____`
- README updated with sample outputs: `____ / ____`
