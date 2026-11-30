-- Step 13: simple row checks DQ03, DQ04, DQ06 (C03)
USE OISS_Practice;
GO
CREATE OR ALTER VIEW meta.v_dq_row_checks AS
WITH base AS (
    SELECT record_id, scheme_code, financial_year, geo_level_as_reported, geo_name_as_reported,
           scheme_status_in_period, achieved_value,
           TRY_CAST(achieved_value AS FLOAT) AS achieved,
           TRY_CAST(target_value   AS FLOAT) AS target
    FROM stg.v_fact_local_latest
)
SELECT N'DQ03' AS rule_id, record_id, scheme_code, financial_year,
       geo_level_as_reported, geo_name_as_reported, achieved, target,
       N'Negative value' AS detail
FROM base
WHERE achieved < 0 OR target < 0
UNION ALL
SELECT N'DQ04', record_id, scheme_code, financial_year,
       geo_level_as_reported, geo_name_as_reported, achieved, target,
       N'Blank while the scheme was running'
FROM base
WHERE achieved_value IS NULL
  AND scheme_status_in_period NOT LIKE N'%not applicable%'
UNION ALL
SELECT N'DQ06', record_id, scheme_code, financial_year,
       geo_level_as_reported, geo_name_as_reported, achieved, target,
       N'Achieved above target'
FROM base
WHERE target > 0 AND achieved > target;
GO
UPDATE meta.dq_rule SET status = N'Built' WHERE rule_id IN (N'DQ03', N'DQ04', N'DQ06');
UPDATE meta.dq_rule
SET check_logic = N'Achieved value blank while the scheme was running (status is not "not applicable")'
WHERE rule_id = N'DQ04';
GO
-- Check 1: expect DQ03 77, DQ04 170, DQ06 486
SELECT rule_id, COUNT(*) AS flagged FROM meta.v_dq_row_checks GROUP BY rule_id ORDER BY rule_id;

-- Check 2: blanks explained; expect Excused 1483, Flagged 170
SELECT CASE WHEN scheme_status_in_period LIKE N'%not applicable%'
            THEN N'Excused: scheme not running' ELSE N'Flagged: DQ04' END AS blank_type,
       COUNT(*) AS blank_rows
FROM stg.v_fact_local_latest
WHERE achieved_value IS NULL
GROUP BY CASE WHEN scheme_status_in_period LIKE N'%not applicable%'
              THEN N'Excused: scheme not running' ELSE N'Flagged: DQ04' END;

-- Check 3: expect Built 5, Planned 9
SELECT status, COUNT(*) AS rules FROM meta.dq_rule GROUP BY status;