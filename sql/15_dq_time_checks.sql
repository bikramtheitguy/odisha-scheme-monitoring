-- Step 15: time checks DQ07, DQ09, DQ10 (C03)
USE OISS_Practice;
GO
CREATE OR ALTER VIEW meta.v_dq_time_checks AS
WITH base AS (
    SELECT record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported,
           period_basis, value_type, received_date,
           TRY_CAST(achieved_value AS FLOAT) AS achieved
    FROM stg.v_fact_local_latest
),
cum AS (
    SELECT *, LAG(achieved) OVER (PARTITION BY scheme_code, geo_level_as_reported,
                                               district_as_reported, geo_name_as_reported
                                  ORDER BY financial_year) AS previous_year
    FROM base
    WHERE value_type = N'Stock (cumulative)' AND period_basis = N'FY' AND achieved >= 0
)
SELECT N'DQ07' AS rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
       district_as_reported, geo_name_as_reported, achieved, previous_year,
       N'Cumulative figure below previous year' AS detail
FROM cum
WHERE achieved < previous_year
UNION ALL
SELECT N'DQ09', record_id, scheme_code, financial_year, geo_level_as_reported,
       district_as_reported, geo_name_as_reported, achieved, NULL,
       N'Calendar-year figures in a financial-year return'
FROM base
WHERE period_basis = N'CY'
UNION ALL
SELECT N'DQ10', record_id, scheme_code, financial_year, geo_level_as_reported,
       district_as_reported, geo_name_as_reported, achieved, NULL,
       N'No received date'
FROM base
WHERE received_date IS NULL;
GO
UPDATE meta.dq_rule SET status = N'Built' WHERE rule_id IN (N'DQ07', N'DQ09', N'DQ10');
UPDATE meta.dq_rule SET check_logic =
    N'A "Stock (cumulative)" figure lower than the same unit''s previous year; "as on 31 Mar" stocks can fall legitimately and are left to DQ02'
WHERE rule_id = N'DQ07';
UPDATE meta.dq_rule SET check_logic =
    N'Calendar-year figures in a financial-year return; part-year rows are explained by scheme status in this data and are not flagged'
WHERE rule_id = N'DQ09';
UPDATE meta.dq_rule SET check_logic =
    N'No received date (row flag); lateness is measured as an on-time rate in the scorecard, not as row flags'
WHERE rule_id = N'DQ10';
GO
-- Check 1: expect DQ07 39, DQ09 43, DQ10 83
SELECT rule_id, COUNT(*) AS flagged FROM meta.v_dq_time_checks GROUP BY rule_id ORDER BY rule_id;

-- Check 2: timeliness snapshot; expect Late 30116, On time 15747, Undated 83
SELECT CASE WHEN received_date IS NULL THEN N'Undated'
            WHEN TRY_CAST(received_date AS DATE) > TRY_CAST(due_date AS DATE) THEN N'Late'
            ELSE N'On time' END AS timeliness,
       COUNT(*) AS returns
FROM stg.v_fact_local_latest
GROUP BY CASE WHEN received_date IS NULL THEN N'Undated'
              WHEN TRY_CAST(received_date AS DATE) > TRY_CAST(due_date AS DATE) THEN N'Late'
              ELSE N'On time' END;

-- Check 3: expect Built 8, Planned 6
SELECT status, COUNT(*) AS rules FROM meta.dq_rule GROUP BY status;