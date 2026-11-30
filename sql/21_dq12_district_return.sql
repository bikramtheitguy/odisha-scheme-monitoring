-- Step 21: district return reconciliation DQ12 (C03)
-- Tolerance 1% is example/assumed.
USE OISS_Practice;
GO
CREATE OR ALTER VIEW meta.v_dq12_district_return AS
WITH district_names AS (
    SELECT district_id, district_name AS name FROM stg.district
    UNION
    SELECT canonical_id, alias FROM stg.geo_alias WHERE entity_type = N'District'
),
unit_sum AS (
    SELECT g.scheme_code, g.district_id, g.financial_year,
           SUM(TRY_CAST(l.achieved_value AS FLOAT)) AS unit_total,
           SUM(CASE WHEN g.geo_level_as_reported = N'Block'
                    THEN TRY_CAST(l.achieved_value AS FLOAT) END) AS block_total,
           SUM(CASE WHEN g.geo_level_as_reported = N'ULB'
                    THEN TRY_CAST(l.achieved_value AS FLOAT) END) AS ulb_total,
           COUNT(TRY_CAST(l.achieved_value AS FLOAT)) AS values_reported
    FROM stg.geo_resolved AS g
    JOIN stg.v_fact_local_latest AS l ON l.record_id = g.record_id
    WHERE g.period_basis = N'FY' AND g.unit_id IS NOT NULL
      AND g.geo_level_as_reported IN (N'Block', N'ULB')
    GROUP BY g.scheme_code, g.district_id, g.financial_year
),
ret AS (
    SELECT r.record_id, r.scheme_code, r.financial_year, r.district_as_reported,
           (SELECT MAX(dn.district_id) FROM district_names AS dn
            WHERE dn.name = r.district_as_reported) AS district_id,
           TRY_CAST(r.achieved_value AS FLOAT) AS return_value
    FROM stg.fact_district_return AS r
),
cmp AS (
    SELECT rt.*, us.unit_total, us.block_total, us.ulb_total,
           LAG(rt.return_value) OVER (PARTITION BY rt.scheme_code, rt.district_id
                                      ORDER BY rt.financial_year) AS previous_return
    FROM ret AS rt
    LEFT JOIN unit_sum AS us
           ON us.scheme_code = rt.scheme_code AND us.district_id = rt.district_id
          AND us.financial_year = rt.financial_year
),
flagged AS (
    SELECT cmp.*,
           CASE WHEN ulb_total > 0
                     AND ABS(return_value - block_total) <= 0.01 * block_total
                     AND ulb_total >= 0.01 * unit_total
                     AND ABS(return_value - unit_total) > 0.01 * unit_total
                     THEN N'Return appears to leave out towns (ULBs)'
                WHEN return_value = previous_return
                     AND ABS(return_value - unit_total) > 0.01 * unit_total
                     THEN N'Return repeats last year''s figure'
                WHEN ABS(return_value - unit_total) > 0.01 * unit_total
                     THEN N'Return differs from the sum of unit rows by more than 1%'
           END AS detail
    FROM cmp
    WHERE return_value > 0 AND unit_total > 0
)
SELECT N'DQ12' AS rule_id, f.record_id, f.scheme_code, f.financial_year,
       N'District' AS geo_level_as_reported, f.district_as_reported,
       d.district_name AS geo_name_as_reported,
       f.return_value, f.unit_total,
       ROUND(100.0 * (f.return_value - f.unit_total) / f.unit_total, 1) AS pct_difference,
       f.detail
FROM flagged AS f
LEFT JOIN stg.district AS d ON d.district_id = f.district_id
WHERE f.detail IS NOT NULL
UNION ALL
SELECT N'DQ12', NULL, us.scheme_code, us.financial_year, N'District',
       d.district_name, d.district_name, NULL, us.unit_total, NULL,
       N'District return not received'
FROM unit_sum AS us
LEFT JOIN stg.district AS d ON d.district_id = us.district_id
WHERE us.values_reported > 0
  AND NOT EXISTS (SELECT 1 FROM ret
                  WHERE ret.scheme_code = us.scheme_code AND ret.district_id = us.district_id
                    AND ret.financial_year = us.financial_year);
GO
UPDATE meta.dq_rule
SET status = N'Built',
    check_logic = N'District return compared with the sum of its block and ULB rows: not received; leaves out towns; repeats last year while units changed; or differs by more than the tolerance',
    targets_issue = N'return-differs-from-unit-sum; district-return-excludes-urban; stale-copy-of-previous-year; missing-district-return'
WHERE rule_id = N'DQ12';
GO
-- Check 1: expect differs 1106, not received 51, leaves out towns 99, repeats 109
SELECT detail, COUNT(*) AS flagged
FROM meta.v_dq12_district_return GROUP BY detail ORDER BY detail;

-- Check 2: expect Built 14 (all rules)
SELECT status, COUNT(*) AS rules FROM meta.dq_rule GROUP BY status;