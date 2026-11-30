-- Step 18: missing submissions DQ05 (C03)
-- Expected returns are derived from reporting history (design assumption);
-- production would use an official assignment of units to schemes.
USE OISS_Practice;
GO
CREATE OR ALTER VIEW meta.v_dq05_missing AS
WITH rows_ AS (
    SELECT g.scheme_code, g.financial_year, g.geo_level_as_reported AS lvl,
           g.district_id, g.unit_id, l.period_basis
    FROM stg.v_geo_resolved AS g
    JOIN stg.v_fact_local_latest AS l ON l.record_id = g.record_id
),
fy AS (
    SELECT DISTINCT financial_year,
           DATEFROMPARTS(TRY_CAST(LEFT(financial_year, 4) AS INT), 4, 1)      AS fy_start,
           DATEFROMPARTS(TRY_CAST(LEFT(financial_year, 4) AS INT) + 1, 3, 31) AS fy_end
    FROM rows_
    WHERE period_basis = N'FY'
),
units AS (
    SELECT scheme_code, lvl, unit_id, MAX(district_id) AS district_id
    FROM rows_
    WHERE unit_id IS NOT NULL AND period_basis = N'FY'
    GROUP BY scheme_code, lvl, unit_id
),
grid AS (
    SELECT un.scheme_code, un.lvl, un.unit_id, un.district_id, fy.financial_year
    FROM units AS un
    CROSS JOIN fy
    LEFT JOIN stg.ulb AS u ON un.lvl = N'ULB' AND u.ulb_id = un.unit_id
    WHERE NOT (ISNULL(TRY_CAST(u.valid_from AS DATE), '19000101') > fy.fy_end
            OR ISNULL(TRY_CAST(u.valid_to   AS DATE), '99991231') < fy.fy_start)
),
missing AS (
    SELECT gr.*
    FROM grid AS gr
    WHERE NOT EXISTS (SELECT 1 FROM rows_ AS r
                      WHERE r.period_basis = N'FY' AND r.scheme_code = gr.scheme_code
                        AND r.lvl = gr.lvl AND r.unit_id = gr.unit_id
                        AND r.financial_year = gr.financial_year)
      AND NOT EXISTS (SELECT 1 FROM rows_ AS r
                      WHERE r.period_basis = N'CY' AND r.scheme_code = gr.scheme_code
                        AND r.unit_id = gr.unit_id
                        AND r.financial_year = N'CY ' + LEFT(gr.financial_year, 4))
)
SELECT N'DQ05' AS rule_id, CAST(NULL AS NVARCHAR(50)) AS record_id,
       m.scheme_code, m.financial_year, m.lvl AS geo_level_as_reported,
       d.district_name AS district_as_reported,
       COALESCE(b.block_name, u.ulb_name, d2.district_name,
                (SELECT MAX(c.circle_name) FROM stg.bridge_circle_district AS c
                 WHERE c.circle_id = m.unit_id)) AS geo_name_as_reported,
       CASE WHEN EXISTS (SELECT 1 FROM rows_ AS r
                         WHERE r.unit_id IS NULL AND r.scheme_code = m.scheme_code
                           AND r.financial_year = m.financial_year
                           AND r.district_id = m.district_id
                           AND (r.lvl = m.lvl
                                OR r.lvl NOT IN (N'District', N'Block', N'ULB', N'Electrical circle')))
                 THEN N'Possibly reported under an unrecognised name (see DQ08)'
            WHEN m.financial_year = (SELECT MAX(financial_year) FROM fy)
                 THEN N'Not received for the latest year'
            ELSE N'No return for this year' END AS detail
FROM missing AS m
LEFT JOIN stg.district AS d  ON d.district_id = m.district_id
LEFT JOIN stg.block    AS b  ON m.lvl = N'Block'    AND b.block_id = m.unit_id
LEFT JOIN stg.ulb      AS u  ON m.lvl = N'ULB'      AND u.ulb_id = m.unit_id
LEFT JOIN stg.district AS d2 ON m.lvl = N'District' AND d2.district_id = m.unit_id;
GO
UPDATE meta.dq_rule
SET status = N'Built',
    check_logic = N'A unit that reports the scheme in other years has no return for this year (ULB validity respected; a calendar-year return for the same year counts as received, see DQ09); labelled separately when an unrecognised name in the same district may be the missing return'
WHERE rule_id = N'DQ05';
GO
-- Check 1: expect No return 318, Not received for the latest year 165, Possibly unrecognised 157
SELECT detail, COUNT(*) AS gaps FROM meta.v_dq05_missing GROUP BY detail ORDER BY detail;

-- Check 2: expect Built 12, Planned 2
SELECT status, COUNT(*) AS rules FROM meta.dq_rule GROUP BY status;