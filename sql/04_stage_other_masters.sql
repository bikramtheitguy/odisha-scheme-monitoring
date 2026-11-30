/* ============================================================================
   Step 4 - Stage the other master and lookup files
            05_geo_alias.csv            other spellings -> master name
            06_dim_scheme.csv           scheme registry (status, sources)
            07_scheme_version.csv       scheme x financial year: name, status
            08_reporting_entity.csv     who reports (DISCOMs, water agencies)
            09_bridge_circle_district.csv  electrical circle <-> district
   ----------------------------------------------------------------------------
   Re-run  : safe. The tables are dropped and reloaded.
   Before running: turn on SQLCMD Mode (Query menu > SQLCMD Mode) and set
   DataFolder below - see the notes at the top of 02_stage_district.sql.
   ============================================================================ */

:setvar DataFolder "C:\oiss_data"

USE OISS_Practice;
GO

-- 4a. Staging tables (all text).

-- Alias = another spelling of the same place, e.g. Khurda -> Khordha,
-- Jaypore -> Jeypore. Used later to map what departments send to the master.
DROP TABLE IF EXISTS stg.geo_alias;
CREATE TABLE stg.geo_alias (
    entity_type     NVARCHAR(200),
    alias           NVARCHAR(200),
    canonical_id    NVARCHAR(50),
    canonical_name  NVARCHAR(200),
    alias_source    NVARCHAR(400)
);

-- key_facts and sources hold long text, so they use NVARCHAR(MAX)
-- (up to about 2 GB) instead of a fixed length.
DROP TABLE IF EXISTS stg.scheme;
CREATE TABLE stg.scheme (
    scheme_code              NVARCHAR(50),
    department               NVARCHAR(200),
    current_name             NVARCHAR(200),
    scheme_type              NVARCHAR(200),
    geo_grain                NVARCHAR(50),
    unit                     NVARCHAR(50),
    value_type               NVARCHAR(50),
    target_measure           NVARCHAR(200),
    achieved_measure         NVARCHAR(200),
    status_as_of_2026_11_28  NVARCHAR(200),
    verification_status      NVARCHAR(200),
    key_facts                NVARCHAR(MAX),
    sources                  NVARCHAR(MAX)
);

-- One row per scheme per financial year: the name in use that year, its
-- status (active, renamed, not yet launched, ended) and months covered.
DROP TABLE IF EXISTS stg.scheme_version;
CREATE TABLE stg.scheme_version (
    scheme_code              NVARCHAR(50),
    financial_year           NVARCHAR(50),
    fy_start                 NVARCHAR(50),
    fy_end                   NVARCHAR(50),
    scheme_name_as_reported  NVARCHAR(200),
    status_in_period         NVARCHAR(200),
    months_covered           NVARCHAR(50),
    note                     NVARCHAR(400)
);

-- DISCOM = electricity distribution company. The four old DISCOMs were taken
-- over by successor companies between 1 Jun 2020 and 1 Apr 2021, so in a
-- takeover year the reporting entity changes part-way through the year.
DROP TABLE IF EXISTS stg.reporting_entity;
CREATE TABLE stg.reporting_entity (
    entity       NVARCHAR(50),
    entity_type  NVARCHAR(200),
    valid_from   NVARCHAR(50),
    valid_to     NVARCHAR(50),
    successor    NVARCHAR(50),
    source       NVARCHAR(400)
);

-- Bridge table: electricity is reported by electrical circle, not district.
-- allocation_weight splits a circle's figure across districts.
-- ILLUSTRATIVE weights - not official.
DROP TABLE IF EXISTS stg.bridge_circle_district;
CREATE TABLE stg.bridge_circle_district (
    circle_id           NVARCHAR(50),
    circle_name         NVARCHAR(200),
    predecessor_discom  NVARCHAR(50),
    successor_discom    NVARCHAR(50),
    takeover_date       NVARCHAR(50),
    district_id         NVARCHAR(50),
    district_name       NVARCHAR(200),
    allocation_weight   NVARCHAR(50),
    note                NVARCHAR(400)
);
GO

-- 4b. Load the five CSV files.
BULK INSERT stg.geo_alias
FROM '$(DataFolder)\05_geo_alias.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');

BULK INSERT stg.scheme
FROM '$(DataFolder)\06_dim_scheme.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');

BULK INSERT stg.scheme_version
FROM '$(DataFolder)\07_scheme_version.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');

BULK INSERT stg.reporting_entity
FROM '$(DataFolder)\08_reporting_entity.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');

BULK INSERT stg.bridge_circle_district
FROM '$(DataFolder)\09_bridge_circle_district.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');
GO

-- 4c. Check. Expected: geo_alias 61, scheme 19, scheme_version 190
--     (19 schemes x 10 years), reporting_entity 10, bridge_circle_district 34
SELECT N'geo_alias'              AS table_name, COUNT(*) AS row_count FROM stg.geo_alias
UNION ALL
SELECT N'scheme',                               COUNT(*)              FROM stg.scheme
UNION ALL
SELECT N'scheme_version',                       COUNT(*)              FROM stg.scheme_version
UNION ALL
SELECT N'reporting_entity',                     COUNT(*)              FROM stg.reporting_entity
UNION ALL
SELECT N'bridge_circle_district',               COUNT(*)              FROM stg.bridge_circle_district;
