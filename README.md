# Hospital BI
Sample project for Urban Level 1 Trauma Center  
**Hospital BI SQL Pack (v0.1)**

> **Synthetic Data & Verification Notice:** All records in this project are synthetic placeholders with no protected health information (PHI) or real patient/hospital data. While repository file paths below reflect the file tree visible in screenshots, the contents and execution results of the SQL queries, Python data generator, Power BI workbook, and validation checks have **not** been independently inspected or verified here; run and inspect them in your own environment before relying on outputs.

## Context

### Purpose
A small, synthetic hospital dataset, SQL query pack, and BI artifact set intended to prototype and demonstrate BI/analytics workflows for hospital operations.

### Organization Flavor
Modeled conceptually on publicly available information about a private urban Level 1 Trauma Center (Level 1 Trauma Center profile, safety-net payer mix, ~60k ED visits/year baseline reference, teaching hospital context). Actual numbers in synthetic files may not match real-world distributions.

### Data Ethics
Fully synthetic; no PHI. Do not treat synthetic figures as clinical benchmarks or actual hospital performance.

## Repository Structure

* `/data`
  * Core source tables: `admissions.csv`, `diag.csv`, `ed_visits.csv`, `providers.csv`
  * Query runner outputs: `kpi_runner_export.csv`, `kpi_runner_export_summary.xlsx`
* `/queries`
  * `01_create_tables.sql` — DDL table definitions
  * `10_queries.sql` — 10 operational KPI queries
  * `kpi_runner.sql` — combined/runner query script (verify exact purpose and output target)
* `/scripts`
  * `generate_hospital_data.py` — Python script for generating synthetic hospital CSV data (verify CLI arguments, dependencies, and seed logic before running)
* `/source docs`
  * `Discharge by Noon Checklist.docx` (confirm any additional files in `/source docs`)
* `/artifacts`
  * Power BI & visual deliverables: `HospitalBI.pbix`, `HospitalBI.pdf`, `PBIX_demo.png`
  * Project documentation & governance: `Hospital BI README.docx`, `RACI_Matrix_Overview.docx`, `RACI_Matrix_With_Descriptions.xlsx`
  * Snapshot KPI exports: `kpi_90days.csv`, `kpi_alltime.csv`
* Root files (confirm exact presence/status at repo root): `README.md`, `README.html`, `validation_checklist.md`, `hospital.db`, `Power BI Data Analysis - Urban Trauma Center.docx`, `.gitattributes`

## Data Model (Core CSVs in `/data`)

* `admissions.csv`: `admission_id`, `patient_id`, `admit_dt`, `discharge_dt`, `admit_src`, `discharge_disp`, `payer`, `ed_flag`, `ward`, `race_ethnicity`, `trauma_flag`
* `diag.csv`: `encounter_id`, `admission_id`, `icd10`, `primary_flag`
* `ed_visits.csv`: `visit_id`, `patient_id`, `arrival_ts`, `triage_level`, `door_to_doc_min`, `dispo`, `stroke_alert`, `stemi_alert`, `language`
* `providers.csv`: `provider_id`, `dept`, `specialty`, `npi`

### Relationships (As Documented; Confirm Against `01_create_tables.sql`)
* `admissions` 1–* `diag` (via `admission_id`)
* `ed_visits` is independent (no direct foreign key to `admissions` in v0.1)
* `providers` is a small reference table (not joined in v0.1 KPIs)

## Tech Stack
* **Database Engine:** SQLite (referenced with DB Browser for SQLite; SQL Server portability is unverified without testing dialect differences).
* **Data Generation:** Python (`/scripts/generate_hospital_data.py` — confirm Python version and required packages).
* **Visualization & Reporting:** Power BI (`HospitalBI.pbix`) and Excel (`kpi_runner_export_summary.xlsx`, `RACI_Matrix_With_Descriptions.xlsx`).

## Setup & Usage

1. *(Optional)* Regenerate synthetic CSVs using `/scripts/generate_hospital_data.py` (inspect the script first to confirm output paths and whether it overwrites `/data/*.csv`).
2. Use the root `hospital.db` file if present, or create a new `hospital.db` in the project root.
3. Run `/queries/01_create_tables.sql` to create or reset tables (verify column names and types match `/data/*.csv`).
4. Import the four core CSVs (`admissions.csv`, `diag.csv`, `ed_visits.csv`, `providers.csv`) from `/data` into matching tables (confirm header handling, date/timestamp formats, and `NULL` values during import).
5. Open `/queries/10_queries.sql` (and/or `/queries/kpi_runner.sql`) and execute queries `01`–`10` (inspect results; query logic and edge cases are unverified here).

## KPIs (Documented for `/queries/10_queries.sql` — Logic Unverified)

1. **Admissions by day/week** — volume trend for capacity planning.
2. **Average Length of Stay (LOS)** — excludes active admissions.
3. **30-day readmissions (all-cause)** — subset by payer as needed.
4. **Top primary diagnoses** — case mix overview.
5. **Discharge disposition mix** — post-acute flow/mortality proxy.
6. **ED LWBS rate** — access/throughput pressure.
7. **ED Door-to-Doc avg and P90 (approx)** — timeliness/bottlenecks.
8. **Payer mix distribution** — safety-net profile/revenue planning.
9. **Equity slice: Door-to-Doc by ward or race_ethnicity (aggregate)** — confirm how `door_to_doc_min` (`ed_visits`) relates to `ward` or `race_ethnicity` (`admissions`) in the SQL, since `ed_visits` has no direct foreign key to `admissions` in v0.1.
10. **KPI assemble** — single-row combined signals.

## Validation Checklist (`validation_checklist.md` — Status Unconfirmed)

Planned checks listed for validation (execution status unverified):
* Row counts
* LOS spot checks
* Readmission logic
* Null handling
* ED sanity

## Artifacts, Source Docs & Power BI Mock

* **Power BI file & visual exports (`/artifacts`):** `HospitalBI.pbix`, `HospitalBI.pdf`, and `PBIX_demo.png` (single-page 16:9 layout at 1280×720; Date and Dispo slicers; four KPI cards; Payer Mix matrix; Admissions trend line).
* **Project governance & documentation (`/artifacts` & root):** `RACI_Matrix_Overview.docx`, `RACI_Matrix_With_Descriptions.xlsx`, `Hospital BI README.docx`, and `Power BI Data Analysis - Urban Trauma Center.docx`.
* **Source reference material (`/source docs`):** `Discharge by Noon Checklist.docx` (confirm full folder contents).
* **Pre-generated KPI snapshots (`/artifacts` & `/data`):** `kpi_90days.csv`, `kpi_alltime.csv`, `kpi_runner_export.csv`, and `kpi_runner_export_summary.xlsx`.

## Assumptions & Limitations

* **Synthetic data only:** Distributions, timestamps, acuity flags, and durations are generated synthetically and do not reflect actual hospital operations.
* **No ED-to-inpatient join:** `ed_visits` does not link directly to `admissions` in v0.1 (`ed_flag` approximates origin).
* **Approximate percentiles in SQLite:** Percentiles such as P90 are approximated in SQLite and have not been benchmarked or verified here.
* **Unverified execution & checks:** Query runtime behavior, join/slicing assumptions, Python script parameters, `hospital.db` state, and validation check outcomes remain unverified until tested directly.

## Sources
* Academic Medical Center Public Operational Metrics (Annual ED Vol / Trauma Center Metrics Baseline)
* AHA Metropolitan Anchor Hospital Case Study Series

## License
MIT for code/queries; data is fictional and free to use.
