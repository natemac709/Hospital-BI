-- 01. Admissions by day (first 15)
SELECT substr(admit_dt, 1, 10) AS admit_date,
       COUNT(*) AS admits
FROM admissions
GROUP BY substr(admit_dt, 1, 10)
ORDER BY admit_date
LIMIT 15;

-- 02. Average LOS on completed discharges
SELECT ROUND(AVG(julianday(discharge_dt) - julianday(admit_dt)), 2) AS avg_los_days
FROM admissions
-- Active stays lack a discharge date; exclude them from completed LOS and discharge mix.
WHERE discharge_dt IS NOT NULL
  AND discharge_dt <> ''
  AND julianday(discharge_dt) >= julianday(admit_dt);

-- 03. 30-day readmissions (pair count within 1 to 30 days after discharge)
SELECT COUNT(*) AS readmit_pairs
FROM admissions a
JOIN admissions b
  ON a.patient_id = b.patient_id
 AND julianday(b.admit_dt) > julianday(a.discharge_dt)
 AND (julianday(b.admit_dt) - julianday(a.discharge_dt)) <= 30
WHERE a.discharge_dt IS NOT NULL
  AND a.discharge_dt <> '';

-- 04. Top 10 primary diagnoses
SELECT icd10,
       COUNT(*) AS dx_count
FROM diag
WHERE primary_flag = 1
GROUP BY icd10
ORDER BY dx_count DESC
LIMIT 10;

-- 05. Discharge disposition mix (completed discharges only)
WITH completed AS (
    SELECT discharge_disp
    FROM admissions
    WHERE discharge_dt IS NOT NULL
      AND discharge_dt <> ''
      AND julianday(discharge_dt) >= julianday(admit_dt)
),
total AS (
    SELECT COUNT(*) AS n
    FROM completed
)
SELECT COALESCE(discharge_disp, 'Unknown') AS discharge_disp,
       COUNT(*) AS discharges,
       ROUND(100.0 * COUNT(*) / NULLIF((SELECT n FROM total), 0), 1) AS pct
FROM completed
GROUP BY COALESCE(discharge_disp, 'Unknown')
ORDER BY discharges DESC;

-- 06. ED LWBS rate by day (first 15)
SELECT substr(arrival_ts, 1, 10) AS d,
       ROUND(AVG(CASE WHEN LOWER(TRIM(dispo)) = 'lwbs' THEN 1.0 ELSE 0.0 END), 3) AS lwbs_rate
FROM ed_visits
GROUP BY substr(arrival_ts, 1, 10)
ORDER BY d
LIMIT 15;

-- 07. Door-to-Doc average by day (first 15)
SELECT substr(arrival_ts, 1, 10) AS d,
       ROUND(AVG(door_to_doc_min), 1) AS avg_dtd
FROM ed_visits
GROUP BY substr(arrival_ts, 1, 10)
ORDER BY d
LIMIT 15;

-- 08. Payer mix
WITH total AS (
    SELECT COUNT(*) AS n
    FROM admissions
)
SELECT payer,
       COUNT(*) AS visits,
       ROUND(100.0 * COUNT(*) / NULLIF((SELECT n FROM total), 0), 1) AS pct
FROM admissions
GROUP BY payer
ORDER BY visits DESC;

-- 09. Ward ED-origin share on admissions
SELECT ward,
       COUNT(*) AS total_admits,
       SUM(CASE WHEN ed_flag = 1 THEN 1 ELSE 0 END) AS ed_origin_admits,
       ROUND(100.0 * AVG(CASE WHEN ed_flag = 1 THEN 1.0 ELSE 0.0 END), 1) AS ed_origin_pct
FROM admissions
GROUP BY ward
ORDER BY ward;

-- 10. KPI summary (single result grid)
WITH completed AS (
    SELECT julianday(discharge_dt) - julianday(admit_dt) AS los_days
    FROM admissions
    WHERE discharge_dt IS NOT NULL
      AND discharge_dt <> ''
      AND julianday(discharge_dt) >= julianday(admit_dt)
),
readmits AS (
    SELECT COUNT(*) AS n
    FROM admissions a
    JOIN admissions b
      ON a.patient_id = b.patient_id
     AND julianday(b.admit_dt) > julianday(a.discharge_dt)
     AND (julianday(b.admit_dt) - julianday(a.discharge_dt)) <= 30
    WHERE a.discharge_dt IS NOT NULL
      AND a.discharge_dt <> ''
)
SELECT 'admits' AS metric,
       CAST((SELECT COUNT(*) FROM admissions) AS TEXT) AS value
UNION ALL
SELECT 'avg_los_days',
       CAST((SELECT ROUND(AVG(los_days), 2) FROM completed) AS TEXT)
UNION ALL
SELECT 'readmit_pairs',
       CAST((SELECT n FROM readmits) AS TEXT)
UNION ALL
SELECT 'lwbs_rate',
       CAST((SELECT ROUND(AVG(CASE WHEN LOWER(TRIM(dispo)) = 'lwbs' THEN 1.0 ELSE 0.0 END), 3) FROM ed_visits) AS TEXT)
UNION ALL
SELECT 'avg_door_to_doc',
       CAST((SELECT ROUND(AVG(door_to_doc_min), 1) FROM ed_visits) AS TEXT);

-- Combined roll-up view (Section, Metric, Value)
WITH completed_discharges AS (
    SELECT discharge_disp,
           julianday(discharge_dt) - julianday(admit_dt) AS los_days
    FROM admissions
    WHERE discharge_dt IS NOT NULL
      AND discharge_dt <> ''
      AND julianday(discharge_dt) >= julianday(admit_dt)
),
completed_n AS (
    SELECT COUNT(*) AS n
    FROM completed_discharges
),
adm_n AS (
    SELECT COUNT(*) AS n
    FROM admissions
),
readmit_n AS (
    SELECT COUNT(*) AS n
    FROM admissions a
    JOIN admissions b
      ON a.patient_id = b.patient_id
     AND julianday(b.admit_dt) > julianday(a.discharge_dt)
     AND (julianday(b.admit_dt) - julianday(a.discharge_dt)) <= 30
    WHERE a.discharge_dt IS NOT NULL
      AND a.discharge_dt <> ''
),
top_dx AS (
    SELECT icd10,
           COUNT(*) AS dx_count
    FROM diag
    WHERE primary_flag = 1
    GROUP BY icd10
    ORDER BY dx_count DESC
    LIMIT 10
)
-- Combined roll-up casts values to text so counts, percentages, and labels share one column.
SELECT 'Admissions by day' AS Section,
       substr(admit_dt, 1, 10) AS Metric,
       CAST(COUNT(*) AS TEXT) AS Value
FROM admissions
GROUP BY substr(admit_dt, 1, 10)

UNION ALL
SELECT 'Average LOS',
       'avg_los_days',
       CAST(ROUND(AVG(los_days), 2) AS TEXT)
FROM completed_discharges

UNION ALL
SELECT '30-day readmissions',
       'readmit_pairs',
       CAST(n AS TEXT)
FROM readmit_n

UNION ALL
SELECT 'Top diagnoses',
       icd10,
       CAST(dx_count AS TEXT)
FROM top_dx

UNION ALL
SELECT 'Discharge mix',
       COALESCE(discharge_disp, 'Unknown'),
       CAST(COUNT(*) AS TEXT) || ' (' ||
       CAST(ROUND(100.0 * COUNT(*) / NULLIF((SELECT n FROM completed_n), 0), 1) AS TEXT) || '%)'
FROM completed_discharges
GROUP BY COALESCE(discharge_disp, 'Unknown')

UNION ALL
SELECT 'ED LWBS rate by day',
       substr(arrival_ts, 1, 10),
       CAST(ROUND(AVG(CASE WHEN LOWER(TRIM(dispo)) = 'lwbs' THEN 1.0 ELSE 0.0 END), 3) AS TEXT)
FROM ed_visits
GROUP BY substr(arrival_ts, 1, 10)

UNION ALL
SELECT 'Door-to-Doc avg by day',
       substr(arrival_ts, 1, 10),
       CAST(ROUND(AVG(door_to_doc_min), 1) AS TEXT)
FROM ed_visits
GROUP BY substr(arrival_ts, 1, 10)

UNION ALL
SELECT 'Payer mix',
       payer,
       CAST(COUNT(*) AS TEXT) || ' (' ||
       CAST(ROUND(100.0 * COUNT(*) / NULLIF((SELECT n FROM adm_n), 0), 1) AS TEXT) || '%)'
FROM admissions
GROUP BY payer

UNION ALL
-- Admissions and ED visits have no shared visit key in this model; keep ward metrics on admissions.
SELECT 'Ward ED-origin share',
       ward,
       CAST(SUM(CASE WHEN ed_flag = 1 THEN 1 ELSE 0 END) AS TEXT) || ' / ' ||
       CAST(COUNT(*) AS TEXT) || ' (' ||
       CAST(ROUND(100.0 * AVG(CASE WHEN ed_flag = 1 THEN 1.0 ELSE 0.0 END), 1) AS TEXT) || '%)'
FROM admissions
GROUP BY ward

UNION ALL
SELECT 'KPI summary', 'admits', CAST((SELECT n FROM adm_n) AS TEXT)
UNION ALL
SELECT 'KPI summary', 'avg_los_days', CAST((SELECT ROUND(AVG(los_days), 2) FROM completed_discharges) AS TEXT)
UNION ALL
SELECT 'KPI summary', 'readmit_pairs', CAST((SELECT n FROM readmit_n) AS TEXT)
UNION ALL
SELECT 'KPI summary', 'lwbs_rate', CAST((SELECT ROUND(AVG(CASE WHEN LOWER(TRIM(dispo)) = 'lwbs' THEN 1.0 ELSE 0.0 END), 3) FROM ed_visits) AS TEXT)
UNION ALL
SELECT 'KPI summary', 'avg_door_to_doc', CAST((SELECT ROUND(AVG(door_to_doc_min), 1) FROM ed_visits) AS TEXT);
