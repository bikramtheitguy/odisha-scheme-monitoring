-- Step 12: outlier rule DQ02 (C03)
-- Modified z-score > 3.5 (Iglewicz and Hoaglin 1993, via NIST handbook).
-- Fallback 3x / one-third is example/assumed.
-- Unit key includes district: same-named blocks exist in different districts.
USE OISS_Practice;
GO
CREATE OR ALTER VIEW meta.v_dq02_outlier AS
WITH base AS (
    SELECT record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported,
           TRY_CAST(achieved_value AS FLOAT) AS achieved,
           TRY_CAST(target_value   AS FLOAT) AS target
    FROM stg.v_fact_local_latest
),
-- Method 1: achieved/target ratio compared across units of the same scheme, year and level
r1 AS (
    SELECT *, achieved / NULLIF(target, 0) AS x,
           COUNT(*) OVER (PARTITION BY scheme_code, financial_year, geo_level_as_reported) AS n
    FROM base
    WHERE achieved >= 0 AND target > 0
),
r2 AS (
    SELECT *, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY x)
              OVER (PARTITION BY scheme_code, financial_year, geo_level_as_reported) AS med
    FROM r1
),
r3 AS (
    SELECT *, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY ABS(x - med))
              OVER (PARTITION BY scheme_code, financial_year, geo_level_as_reported) AS mad
    FROM r2
),
-- Method 2: rows without a target, compared with the same unit's other years
t1 AS (
    SELECT *, COUNT(*) OVER (PARTITION BY scheme_code, geo_level_as_reported,
                                          district_as_reported, geo_name_as_reported) AS n
    FROM base
    WHERE achieved >= 0
),
t2 AS (
    SELECT *, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY achieved)
              OVER (PARTITION BY scheme_code, geo_level_as_reported,
                                 district_as_reported, geo_name_as_reported) AS med
    FROM t1
),
t3 AS (
    SELECT *, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY ABS(achieved - med))
              OVER (PARTITION BY scheme_code, geo_level_as_reported,
                                 district_as_reported, geo_name_as_reported) AS mad
    FROM t2
),
scored AS (
    SELECT record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported,
           achieved, target, N'Ratio across units' AS method, n,
           0.6745 * (x - med) / NULLIF(mad, 0) AS modified_z,
           CAST(NULL AS FLOAT) AS fold
    FROM r3
    UNION ALL
    SELECT record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported,
           achieved, target, N'Unit time series', n,
           0.6745 * (achieved - med) / NULLIF(mad, 0),
           CASE WHEN med > 0 THEN achieved / NULLIF(med, 0) END
    FROM t3
    WHERE target IS NULL OR target = 0
)
SELECT N'DQ02' AS rule_id, record_id, scheme_code, financial_year,
       geo_level_as_reported, district_as_reported, geo_name_as_reported,
       achieved, target, method, ROUND(modified_z, 2) AS modified_z
FROM scored
WHERE n >= 5
  AND ABS(modified_z) > 3.5
  AND (method = N'Ratio across units' OR fold >= 3 OR fold * 3 <= 1);
GO
UPDATE meta.dq_rule SET status = N'Built' WHERE rule_id = N'DQ02';
GO
-- Check 1: expect Ratio across units 873, Unit time series 10
SELECT method, COUNT(*) AS flagged FROM meta.v_dq02_outlier GROUP BY method;

-- Check 2: the Laxmipur extra digit; expect SSE01-027415, 105750 vs target 10925
SELECT record_id, district_as_reported, achieved, target, modified_z
FROM meta.v_dq02_outlier
WHERE scheme_code = N'SSE01' AND financial_year = N'2024-25'
  AND geo_name_as_reported = N'Laxmipur';