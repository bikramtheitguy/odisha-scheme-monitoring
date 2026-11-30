-- Step 20: urban counted in block DQ11 (C03)
-- Thresholds: 5% materiality, 25% tolerance (example/assumed).
USE OISS_Practice;
GO
CREATE OR ALTER VIEW meta.v_dq11_urban_in_block AS
WITH links AS (
    -- A block and a ULB with the same name in the same district
    SELECT b.block_id, u.ulb_id, u.ulb_name
    FROM stg.block AS b
    JOIN stg.ulb AS u ON u.district_id = b.district_id AND u.ulb_name = b.block_name
    UNION
    -- A new ULB carved out of a parent block
    SELECT u.parent_block_id, u.ulb_id, u.ulb_name
    FROM stg.ulb AS u
    WHERE u.parent_block_id IS NOT NULL
),
vals AS (
    SELECT g.record_id, g.scheme_code, g.financial_year, g.geo_level_as_reported AS lvl,
           g.unit_id, g.district_as_reported, g.geo_name_as_reported,
           TRY_CAST(l.achieved_value AS FLOAT) AS achieved,
           TRY_CAST(l.target_value   AS FLOAT) AS target
    FROM stg.geo_resolved AS g
    JOIN stg.v_fact_local_latest AS l ON l.record_id = g.record_id
    WHERE g.unit_id IS NOT NULL AND g.period_basis = N'FY'
),
blk AS (
    SELECT *, achieved / NULLIF(target, 0) AS ratio
    FROM vals
    WHERE lvl = N'Block' AND target > 0 AND achieved >= 0
),
blk2 AS (
    SELECT *, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY ratio)
              OVER (PARTITION BY scheme_code, unit_id) AS usual_ratio
    FROM blk
)
SELECT N'DQ11' AS rule_id, bk.record_id, bk.scheme_code, bk.financial_year,
       N'Block' AS geo_level_as_reported, bk.district_as_reported, bk.geo_name_as_reported,
       bk.achieved, k.ulb_name AS linked_ulb, uv.achieved AS ulb_value,
       N'Block figure appears to include its town''s own figure' AS detail
FROM blk2 AS bk
JOIN links AS k ON k.block_id = bk.unit_id
JOIN vals AS uv ON uv.lvl = N'ULB' AND uv.unit_id = k.ulb_id
               AND uv.scheme_code = bk.scheme_code AND uv.financial_year = bk.financial_year
WHERE uv.achieved > 0
  AND uv.achieved / NULLIF(bk.target, 0) >= 0.05
  AND ABS((bk.ratio - bk.usual_ratio) - uv.achieved / NULLIF(bk.target, 0))
      < 0.25 * (uv.achieved / NULLIF(bk.target, 0));
GO
UPDATE meta.dq_rule
SET status = N'Built',
    check_logic = N'Block (same-name town in its district, or parent of a new NAC) whose achieved/target jumps above its usual (median) ratio by about the town''s own figure/target',
    threshold = N'Town figure >= 5% of block target; match within 25%',
    threshold_source = N'Example/assumed'
WHERE rule_id = N'DQ11';
GO
-- Check 1: expect 291 flagged, 291 distinct blocks-years
SELECT COUNT(*) AS flagged, COUNT(DISTINCT record_id) AS distinct_rows FROM meta.v_dq11_urban_in_block;

-- Check 2: expect SSE01 121, FSC01 107, FSC02 38, HFW02 17, FSC03 5, HFW03 2, SSE02 1
SELECT scheme_code, COUNT(*) AS flagged
FROM meta.v_dq11_urban_in_block GROUP BY scheme_code ORDER BY flagged DESC;

-- Check 3: expect Built 13, Planned 1
SELECT status, COUNT(*) AS rules FROM meta.dq_rule GROUP BY status;