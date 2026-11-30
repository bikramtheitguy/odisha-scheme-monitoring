-- Step 17: validity checks DQ13, DQ14 (C03)
USE OISS_Practice;
GO
CREATE OR ALTER VIEW meta.v_dq_validity_checks AS
WITH base AS (
    SELECT l.record_id, l.scheme_code, l.financial_year, l.geo_level_as_reported,
           l.district_as_reported, l.geo_name_as_reported, l.reporting_entity,
           l.scheme_status_in_period, g.unit_id,
           TRY_CAST(l.achieved_value AS FLOAT) AS achieved,
           TRY_CAST(LEFT(l.financial_year, 4) AS INT) AS start_year
    FROM stg.v_fact_local_latest AS l
    JOIN stg.v_geo_resolved AS g ON g.record_id = l.record_id
),
p AS (
    SELECT *,
           CASE WHEN scheme_status_in_period LIKE N'%Jan-Mar%'
                THEN DATEFROMPARTS(start_year + 1, 1, 1)
                ELSE DATEFROMPARTS(start_year, 4, 1) END AS period_start,
           DATEFROMPARTS(start_year + 1, 3, 31) AS period_end
    FROM base
)
SELECT N'DQ13' AS rule_id, p.record_id, p.scheme_code, p.financial_year, p.geo_level_as_reported,
       p.district_as_reported, p.geo_name_as_reported, p.achieved,
       N'Zero reported when the scheme was not running' AS detail
FROM p
WHERE p.scheme_status_in_period LIKE N'%not applicable%' AND p.achieved = 0
UNION ALL
SELECT N'DQ14', p.record_id, p.scheme_code, p.financial_year, p.geo_level_as_reported,
       p.district_as_reported, p.geo_name_as_reported, p.achieved,
       N'Figure reported when the scheme was not running'
FROM p
WHERE p.scheme_status_in_period LIKE N'%not applicable%' AND p.achieved > 0
UNION ALL
SELECT N'DQ14', p.record_id, p.scheme_code, p.financial_year, p.geo_level_as_reported,
       p.district_as_reported, p.geo_name_as_reported, p.achieved,
       CASE WHEN TRY_CAST(e.valid_to AS DATE) < p.period_start
            THEN N'Reporting entity had ceased before this period'
            ELSE N'Predecessor entity for part of the year; do not add to the successor''s year-end stock' END
FROM p
JOIN stg.reporting_entity AS e ON e.entity = p.reporting_entity
WHERE TRY_CAST(e.valid_to AS DATE) < p.period_end
UNION ALL
SELECT N'DQ14', p.record_id, p.scheme_code, p.financial_year, p.geo_level_as_reported,
       p.district_as_reported, p.geo_name_as_reported, p.achieved,
       N'ULB name not valid for this period'
FROM p
JOIN stg.ulb AS u ON u.ulb_id = p.unit_id
WHERE p.geo_level_as_reported = N'ULB'
  AND (TRY_CAST(u.valid_to AS DATE) < p.period_start
       OR TRY_CAST(u.valid_from AS DATE) > p.period_end);
GO
UPDATE meta.dq_rule
SET status = N'Built',
    check_logic = N'Zero reported for a period whose scheme status is "not applicable"; the cell should be blank'
WHERE rule_id = N'DQ13';
UPDATE meta.dq_rule
SET status = N'Built',
    check_logic = N'Non-zero figure when the scheme was not running; reporting entity outside its valid dates (predecessor part-year stock must not be added to the successor); ULB name not valid for the period',
    targets_issue = N'carried-forward-after-scheme-end; predecessor-entity-part-year; old-ulb-name-after-upgrade'
WHERE rule_id = N'DQ14';
GO
-- Check 1: expect DQ13 103; DQ14: not running 3, predecessor 16, ULB name 4
SELECT rule_id, detail, COUNT(*) AS flagged
FROM meta.v_dq_validity_checks
GROUP BY rule_id, detail
ORDER BY rule_id, detail;

-- Check 2: expect Built 11, Planned 3
SELECT status, COUNT(*) AS rules FROM meta.dq_rule GROUP BY status;