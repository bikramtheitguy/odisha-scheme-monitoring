-- Step 29: clean dim and fact layer
-- Pipeline: load stg -> EXEC meta.usp_run_dq -> EXEC fact.usp_load_scheme_achievement
USE OISS_Practice;
GO
-- 29a. Drop in dependency order (fact first)
DROP TABLE IF EXISTS fact.scheme_achievement;
DROP TABLE IF EXISTS dim.geo_unit;
DROP TABLE IF EXISTS dim.scheme;
DROP TABLE IF EXISTS dim.financial_year;
DROP TABLE IF EXISTS dim.district;
GO
-- 29b. Dimensions
CREATE TABLE dim.district (
    district_id   NVARCHAR(10)  NOT NULL CONSTRAINT pk_dim_district PRIMARY KEY,
    district_name NVARCHAR(100) NOT NULL
);
INSERT INTO dim.district (district_id, district_name)
SELECT district_id, district_name FROM stg.district;

CREATE TABLE dim.geo_unit (
    unit_id     NVARCHAR(10)  NOT NULL CONSTRAINT pk_dim_geo_unit PRIMARY KEY,
    geo_level   NVARCHAR(30)  NOT NULL,
    unit_name   NVARCHAR(200) NOT NULL,
    district_id NVARCHAR(10)  NULL CONSTRAINT fk_geo_unit_district REFERENCES dim.district (district_id)
);
INSERT INTO dim.geo_unit (unit_id, geo_level, unit_name, district_id)
SELECT district_id, N'District', district_name, district_id FROM stg.district
UNION ALL
SELECT block_id, N'Block', block_name, district_id FROM stg.block
UNION ALL
SELECT ulb_id, N'ULB', ulb_name, district_id FROM stg.ulb
UNION ALL
SELECT circle_id, N'Electrical circle', MAX(circle_name), NULL
FROM stg.bridge_circle_district GROUP BY circle_id;

CREATE TABLE dim.scheme (
    scheme_code      NVARCHAR(10)  NOT NULL CONSTRAINT pk_dim_scheme PRIMARY KEY,
    department       NVARCHAR(200) NOT NULL,
    scheme_name      NVARCHAR(400) NOT NULL,
    scheme_type      NVARCHAR(100) NULL,
    geo_grain        NVARCHAR(50)  NULL,
    unit             NVARCHAR(50)  NULL,
    value_type       NVARCHAR(50)  NULL,
    target_measure   NVARCHAR(200) NULL,
    achieved_measure NVARCHAR(200) NULL
);
INSERT INTO dim.scheme
SELECT scheme_code, department, current_name, scheme_type, geo_grain, unit,
       value_type, target_measure, achieved_measure
FROM stg.scheme;

CREATE TABLE dim.financial_year (
    financial_year NVARCHAR(10) NOT NULL CONSTRAINT pk_dim_financial_year PRIMARY KEY,
    start_date     DATE NOT NULL,
    end_date       DATE NOT NULL,
    fy_order       INT  NOT NULL
);
INSERT INTO dim.financial_year (financial_year, start_date, end_date, fy_order)
SELECT DISTINCT financial_year,
       DATEFROMPARTS(TRY_CAST(LEFT(financial_year, 4) AS INT), 4, 1),
       DATEFROMPARTS(TRY_CAST(LEFT(financial_year, 4) AS INT) + 1, 3, 31),
       TRY_CAST(LEFT(financial_year, 4) AS INT)
FROM stg.geo_resolved
WHERE period_basis = N'FY';
GO
-- 29c. Fact table
CREATE TABLE fact.scheme_achievement (
    record_id        NVARCHAR(50)  NOT NULL CONSTRAINT pk_fact_scheme_achievement PRIMARY KEY,
    scheme_code      NVARCHAR(10)  NOT NULL CONSTRAINT fk_fact_scheme REFERENCES dim.scheme (scheme_code),
    financial_year   NVARCHAR(10)  NOT NULL CONSTRAINT fk_fact_fy REFERENCES dim.financial_year (financial_year),
    unit_id          NVARCHAR(10)  NOT NULL CONSTRAINT fk_fact_unit REFERENCES dim.geo_unit (unit_id),
    geo_level        NVARCHAR(30)  NOT NULL,
    district_id      NVARCHAR(10)  NULL,
    reporting_entity NVARCHAR(200) NULL,
    months_covered   TINYINT       NULL,
    target_value     DECIMAL(18,2) NULL,
    achieved_value   DECIMAL(18,2) NULL,
    release_status   NVARCHAR(50)  NULL,
    due_date         DATE          NULL,
    received_date    DATE          NULL,
    quality_status   NVARCHAR(10)  NOT NULL CONSTRAINT ck_fact_quality
                     CHECK (quality_status IN (N'Clean', N'Warning', N'Error')),
    dq_run_id        INT           NOT NULL
);
GO
-- 29d. Load procedure: latest returns + quality status from the latest DQ run
CREATE OR ALTER PROCEDURE fact.usp_load_scheme_achievement AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @run_id INT = (SELECT MAX(run_id) FROM meta.dq_run);
    TRUNCATE TABLE fact.scheme_achievement;
    WITH q AS (
        SELECT record_id, MAX(CASE WHEN severity = N'Error' THEN 2 ELSE 1 END) AS worst
        FROM meta.dq_result
        WHERE run_id = @run_id AND record_id IS NOT NULL
        GROUP BY record_id
    )
    INSERT INTO fact.scheme_achievement
        (record_id, scheme_code, financial_year, unit_id, geo_level, district_id, reporting_entity,
         months_covered, target_value, achieved_value, release_status, due_date, received_date,
         quality_status, dq_run_id)
    SELECT g.record_id, g.scheme_code, g.financial_year, g.unit_id, g.geo_level_as_reported,
           gu.district_id, l.reporting_entity,
           TRY_CAST(l.months_covered AS TINYINT),
           TRY_CAST(l.target_value AS DECIMAL(18,2)),
           TRY_CAST(l.achieved_value AS DECIMAL(18,2)),
           l.release_status,
           TRY_CAST(l.due_date AS DATE), TRY_CAST(l.received_date AS DATE),
           CASE q.worst WHEN 2 THEN N'Error' WHEN 1 THEN N'Warning' ELSE N'Clean' END,
           @run_id
    FROM stg.geo_resolved AS g
    JOIN stg.v_fact_local_latest AS l ON l.record_id = g.record_id
    JOIN dim.geo_unit AS gu ON gu.unit_id = g.unit_id
    LEFT JOIN q ON q.record_id = g.record_id
    WHERE g.unit_id IS NOT NULL AND g.period_basis = N'FY';
END
GO
EXEC fact.usp_load_scheme_achievement;
GO
-- Check 1: expect district 30, geo_unit 483, scheme 19, financial_year 10
SELECT (SELECT COUNT(*) FROM dim.district)       AS districts,
       (SELECT COUNT(*) FROM dim.geo_unit)       AS geo_units,
       (SELECT COUNT(*) FROM dim.scheme)         AS schemes,
       (SELECT COUNT(*) FROM dim.financial_year) AS financial_years;

-- Check 2: expect Clean 44294, Warning 1157, Error 309 (total 45760)
SELECT quality_status, COUNT(*) AS rows_ FROM fact.scheme_achievement
GROUP BY quality_status ORDER BY quality_status;

-- Check 3: Koraput, SSE01, FY 2024-25. Expect 18 rows, total 237214, clean-only 131464
SELECT COUNT(*) AS rows_,
       SUM(f.achieved_value) AS total_all,
       SUM(CASE WHEN f.quality_status = N'Clean' THEN f.achieved_value END) AS total_clean_only
FROM fact.scheme_achievement AS f
JOIN dim.district AS d ON d.district_id = f.district_id
WHERE f.scheme_code = N'SSE01' AND f.financial_year = N'2024-25' AND d.district_name = N'Koraput';