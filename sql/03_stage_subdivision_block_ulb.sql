/* ============================================================================
   Step 3 - Stage the rest of the geography masters
            02_dim_subdivision.csv, 03_dim_block.csv, 04_dim_ulb.csv
   ----------------------------------------------------------------------------
   Re-run  : safe. The tables are dropped and reloaded.
   Before running: turn on SQLCMD Mode (Query menu > SQLCMD Mode) and set
   DataFolder below - see the notes at the top of 02_stage_district.sql.

   The geography hierarchy:
     district -> sub-division -> block   (rural)
     district -> sub-division -> ULB     (urban: Urban Local Body, i.e. a
                                          Municipal Corporation, Municipality
                                          or NAC - Notified Area Council)
   ============================================================================ */

:setvar DataFolder "C:\oiss_data"

USE OISS_Practice;
GO

-- 3a. Staging tables (all text).
DROP TABLE IF EXISTS stg.subdivision;
CREATE TABLE stg.subdivision (
    subdivision_id      NVARCHAR(50),
    subdivision_name    NVARCHAR(200),
    district_id         NVARCHAR(50),
    district_name       NVARCHAR(200),
    mapping_confidence  NVARCHAR(200),
    lgd_code            NVARCHAR(50),
    source              NVARCHAR(400)
);

DROP TABLE IF EXISTS stg.block;
CREATE TABLE stg.block (
    block_id                 NVARCHAR(50),
    block_name               NVARCHAR(200),
    block_name_in_source     NVARCHAR(200),
    subdivision_id           NVARCHAR(50),
    subdivision_name         NVARCHAR(200),
    district_id              NVARCHAR(50),
    district_name            NVARCHAR(200),
    sim_population_2016      NVARCHAR(50),
    sim_vulnerability_index  NVARCHAR(50),
    lgd_code                 NVARCHAR(50),
    note                     NVARCHAR(400)
);

-- valid_from / valid_to record when a ULB started or stopped existing, for
-- example Puri Municipality upgraded to a Municipal Corporation (31 Dec 2025
-- in most reports; one source says 1 Jan 2026).
DROP TABLE IF EXISTS stg.ulb;
CREATE TABLE stg.ulb (
    ulb_id                       NVARCHAR(50),
    ulb_name                     NVARCHAR(200),
    ulb_type                     NVARCHAR(200),
    district_id                  NVARCHAR(50),
    district_name                NVARCHAR(200),
    subdivision_id               NVARCHAR(50),
    subdivision_name             NVARCHAR(200),
    valid_from                   NVARCHAR(50),
    valid_to                     NVARCHAR(50),
    successor_ulb_id             NVARCHAR(50),
    parent_block_id              NVARCHAR(50),
    water_operator_illustrative  NVARCHAR(50),
    sim_population_2016          NVARCHAR(50),
    sim_vulnerability_index      NVARCHAR(50),
    lgd_code                     NVARCHAR(50),
    source                       NVARCHAR(400),
    note                         NVARCHAR(400)
);
GO

-- 3b. Load the three CSV files (same options as Step 2).
BULK INSERT stg.subdivision
FROM '$(DataFolder)\02_dim_subdivision.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');

BULK INSERT stg.block
FROM '$(DataFolder)\03_dim_block.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');

BULK INSERT stg.ulb
FROM '$(DataFolder)\04_dim_ulb.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');
GO

-- 3c. Check all four geography tables in one result.
--     UNION ALL stacks the results of several SELECTs on top of each other.
--     Expected: district 30, subdivision 57, block 314, ulb 118
--     (57, not 58: one sub-division could not be identified in the source PDF;
--      118 ULBs = 113 base ULBs + Puri Municipal Corporation + 4 new NACs.)
SELECT N'district'    AS table_name, COUNT(*) AS row_count FROM stg.district
UNION ALL
SELECT N'subdivision',               COUNT(*)              FROM stg.subdivision
UNION ALL
SELECT N'block',                     COUNT(*)              FROM stg.block
UNION ALL
SELECT N'ulb',                       COUNT(*)              FROM stg.ulb;
