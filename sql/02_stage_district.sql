/* ============================================================================
   Step 2 - Stage the district master (file 01_dim_district.csv)
   ----------------------------------------------------------------------------
   Re-run  : safe. The table is dropped and reloaded.

   BEFORE RUNNING
   1. Turn on SQLCMD Mode: Query menu > SQLCMD Mode. The :setvar line below
      turns grey. Without it SSMS stops with "Incorrect syntax was encountered
      while parsing :setvar".
   2. Change DataFolder to the folder that holds the CSV files, as seen from the
      computer where SQL Server runs. No backslash at the end.

   What is :setvar? A SQLCMD variable: a named placeholder. SSMS replaces every
   $(DataFolder) in the script with the value below before running it, so the
   folder path is typed once instead of once per file.
   ============================================================================ */

:setvar DataFolder "C:\oiss_data"

USE OISS_Practice;
GO

-- 2a. Staging table. Every column is NVARCHAR (Unicode text).
--     Staging keeps the file exactly as received, so a bad value (a stray
--     letter in a number, a date in the wrong format) never stops the load.
--     Proper types (numbers, dates) are applied later, in the dim / fact tables.
DROP TABLE IF EXISTS stg.district;
CREATE TABLE stg.district (
    district_id                NVARCHAR(50),
    district_name              NVARCHAR(200),
    portal_alias               NVARCHAR(200),
    n_subdivisions_in_extract  NVARCHAR(50),
    n_blocks                   NVARCHAR(50),
    n_ulbs_active_2026_03_31   NVARCHAR(50),
    sim_population_2016        NVARCHAR(50),
    lgd_code                   NVARCHAR(50),
    source                     NVARCHAR(400)
);
GO

-- 2b. Load the CSV file.
--     FORMAT = 'CSV'     : understands values in "quotes" that contain commas
--     FIRSTROW = 2       : skip the header row
--     CODEPAGE = '65001' : read the file as UTF-8 text
BULK INSERT stg.district
FROM '$(DataFolder)\01_dim_district.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');
GO

-- 2c. Check the row count. Expected: 30
SELECT COUNT(*) AS district_rows
FROM stg.district;

-- 2d. Look at the rows. Expected: 30 rows, D01 Angul to D30 Sundargarh.
--     lgd_code says TO_FILL_FROM_LGD on purpose: the official LGD (Local
--     Government Directory) codes have not been filled in yet.
SELECT *
FROM stg.district
ORDER BY district_id;
