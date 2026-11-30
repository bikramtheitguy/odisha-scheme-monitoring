-- Step 19: materialise the geography resolver (performance)
-- After every staging load run: EXEC stg.usp_refresh_geo_resolved;
-- This file supersedes the v_geo_resolved definition in file 16.
USE OISS_Practice;
GO
-- 19a. Resolver logic under its own name (now also carries period_basis)
CREATE OR ALTER VIEW stg.v_geo_resolve_logic AS
WITH district_names AS (
    SELECT district_id, district_name AS name FROM stg.district
    UNION
    SELECT canonical_id, alias FROM stg.geo_alias WHERE entity_type = N'District'
),
with_district AS (
    SELECT l.record_id, l.scheme_code, l.financial_year, l.geo_level_as_reported,
           l.district_as_reported, l.geo_name_as_reported, l.period_basis,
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
-- 19b. Table to hold the result
IF OBJECT_ID(N'stg.geo_resolved', N'U') IS NULL
CREATE TABLE stg.geo_resolved (
    record_id             NVARCHAR(50)  NOT NULL CONSTRAINT pk_geo_resolved PRIMARY KEY,
    scheme_code           NVARCHAR(50)  NULL,
    financial_year        NVARCHAR(50)  NULL,
    geo_level_as_reported NVARCHAR(200) NULL,
    district_as_reported  NVARCHAR(200) NULL,
    geo_name_as_reported  NVARCHAR(200) NULL,
    period_basis          NVARCHAR(50)  NULL,
    district_id           NVARCHAR(50)  NULL,
    unit_id               NVARCHAR(50)  NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'ix_geo_resolved_unit' AND object_id = OBJECT_ID(N'stg.geo_resolved'))
CREATE INDEX ix_geo_resolved_unit
    ON stg.geo_resolved (scheme_code, unit_id, financial_year)
    INCLUDE (geo_level_as_reported, period_basis, district_id);
GO
-- 19c. Refresh procedure, then run it
CREATE OR ALTER PROCEDURE stg.usp_refresh_geo_resolved AS
BEGIN
    SET NOCOUNT ON;
    TRUNCATE TABLE stg.geo_resolved;
    INSERT INTO stg.geo_resolved (record_id, scheme_code, financial_year, geo_level_as_reported,
                                  district_as_reported, geo_name_as_reported, period_basis,
                                  district_id, unit_id)
    SELECT record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported, period_basis, district_id, unit_id
    FROM stg.v_geo_resolve_logic;
END
GO
EXEC stg.usp_refresh_geo_resolved;
GO
-- 19d. Same view name as before, now reading the table (DQ08 and DQ14 unchanged)
CREATE OR ALTER VIEW stg.v_geo_resolved AS
SELECT record_id, scheme_code, financial_year, geo_level_as_reported,
       district_as_reported, geo_name_as_reported, district_id, unit_id, period_basis
FROM stg.geo_resolved;
GO
-- 19e. DQ05 reads the table directly (logic unchanged)
CREATE OR ALTER VIEW meta.v_dq05_missing AS
WITH rows_ AS (
    SELECT scheme_code, financial_year, geo_level_as_reported AS lvl,
           district_id, unit_id, period_basis
    FROM stg.geo_resolved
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
-- Check 1: expect 45946 rows, 144 unresolved
SELECT COUNT(*) AS rows_, SUM(CASE WHEN unit_id IS NULL THEN 1 ELSE 0 END) AS unresolved
FROM stg.geo_resolved;

-- Check 2: expect the same as Step 18: 318, 165, 157
SELECT detail, COUNT(*) AS gaps FROM meta.v_dq05_missing GROUP BY detail ORDER BY detail;

-- Check 3: DQ08 still works; expect 144
SELECT COUNT(*) AS dq08_flags FROM meta.v_dq08_geography;