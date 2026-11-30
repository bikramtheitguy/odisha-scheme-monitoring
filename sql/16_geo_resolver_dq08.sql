-- Step 16: geography resolver and rule DQ08 (C03)
USE OISS_Practice;
GO
-- 16a. Resolve every reported place to a master ID (official name or alias)
CREATE OR ALTER VIEW stg.v_geo_resolved AS
WITH district_names AS (
    SELECT district_id, district_name AS name FROM stg.district
    UNION
    SELECT canonical_id, alias FROM stg.geo_alias WHERE entity_type = N'District'
),
with_district AS (
    SELECT l.record_id, l.scheme_code, l.financial_year, l.geo_level_as_reported,
           l.district_as_reported, l.geo_name_as_reported,
           (SELECT MAX(dn.district_id) FROM district_names AS dn
            WHERE dn.name = l.district_as_reported) AS district_id
    FROM stg.v_fact_local_latest AS l
)
SELECT w.*,
       CASE w.geo_level_as_reported
         WHEN N'District' THEN
              (SELECT MAX(dn.district_id) FROM district_names AS dn
               WHERE dn.name = w.geo_name_as_reported)
         WHEN N'Block' THEN
              (SELECT MAX(b.block_id) FROM stg.block AS b
               WHERE b.district_id = w.district_id
                 AND (b.block_name = w.geo_name_as_reported
                      OR b.block_name_in_source = w.geo_name_as_reported))
         WHEN N'ULB' THEN COALESCE(
              (SELECT MAX(u.ulb_id) FROM stg.ulb AS u
               WHERE u.district_id = w.district_id AND u.ulb_name = w.geo_name_as_reported),
              (SELECT MAX(a.canonical_id) FROM stg.geo_alias AS a
               JOIN stg.ulb AS u ON u.ulb_id = a.canonical_id
               WHERE a.entity_type = N'ULB' AND u.district_id = w.district_id
                 AND a.alias = w.geo_name_as_reported))
         WHEN N'Electrical circle' THEN COALESCE(
              (SELECT MAX(c.circle_id) FROM stg.bridge_circle_district AS c
               WHERE c.circle_name = w.geo_name_as_reported),
              (SELECT MAX(a.canonical_id) FROM stg.geo_alias AS a
               WHERE a.entity_type = N'Electrical circle' AND a.alias = w.geo_name_as_reported))
       END AS unit_id
FROM with_district AS w;
GO
-- 16b. DQ08: places that cannot be resolved
CREATE OR ALTER VIEW meta.v_dq08_geography AS
SELECT N'DQ08' AS rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
       district_as_reported, geo_name_as_reported,
       CASE WHEN geo_level_as_reported NOT IN (N'District', N'Block', N'ULB', N'Electrical circle')
                 THEN N'Not a reporting level: ' + geo_level_as_reported
            WHEN district_id IS NULL AND geo_level_as_reported <> N'Electrical circle'
                 THEN N'District name not recognised'
            ELSE N'Name not in the master or alias list' END AS detail
FROM stg.v_geo_resolved
WHERE unit_id IS NULL;
GO
UPDATE meta.dq_rule
SET status = N'Built',
    check_logic = N'Place not found in the master or alias list (blocks and ULBs within their district), or reported at a level that is not a reporting unit; known alternative spellings are standardised, not flagged',
    targets_issue = N'unit-name-not-in-master; geography-not-a-district'
WHERE rule_id = N'DQ08';
UPDATE meta.dq_rule
SET targets_issue = targets_issue + N'; old-ulb-name-after-upgrade'
WHERE rule_id = N'DQ14' AND targets_issue NOT LIKE N'%old-ulb-name%';
GO
-- Check 1: expect Name not in the master or alias list 131, Not a reporting level: Tourist centre 13
SELECT detail, COUNT(*) AS flagged FROM meta.v_dq08_geography GROUP BY detail;

-- Check 2: expect Resolved directly 41174, via alternative district spelling 4628, Not resolved 144
SELECT CASE WHEN r.unit_id IS NULL THEN N'Not resolved (DQ08)'
            WHEN r.geo_level_as_reported <> N'Electrical circle'
                 AND r.district_as_reported <> d.district_name
                 THEN N'Resolved via alternative district spelling'
            ELSE N'Resolved directly' END AS outcome,
       COUNT(*) AS rows_
FROM stg.v_geo_resolved AS r
LEFT JOIN stg.district AS d ON d.district_id = r.district_id
GROUP BY CASE WHEN r.unit_id IS NULL THEN N'Not resolved (DQ08)'
              WHEN r.geo_level_as_reported <> N'Electrical circle'
                   AND r.district_as_reported <> d.district_name
                   THEN N'Resolved via alternative district spelling'
              ELSE N'Resolved directly' END;

-- Check 3: expect Built 9, Planned 5
SELECT status, COUNT(*) AS rules FROM meta.dq_rule GROUP BY status;