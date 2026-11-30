/* ============================================================================
   Step 5 - Stage the local returns (file 10_fact_local_annual.csv)
   ----------------------------------------------------------------------------
   One row = one scheme x one unit (block, ULB, electrical circle or district)
   x one financial year, exactly AS THE DEPARTMENT SENT IT: spellings,
   duplicates, provisional and revised versions and blanks are all kept.
   Cleaning happens later, in views and in the dim / fact tables.

   Re-run  : safe. The table is dropped and reloaded.
   Before running: turn on SQLCMD Mode (Query menu > SQLCMD Mode) and set
   DataFolder below - see the notes at the top of 02_stage_district.sql.
   ============================================================================ */

:setvar DataFolder "C:\oiss_data"

USE OISS_Practice;
GO

-- 5a. Staging table (all text, 24 columns).
DROP TABLE IF EXISTS stg.fact_local_annual;
CREATE TABLE stg.fact_local_annual (
    record_id                NVARCHAR(50),
    scheme_code              NVARCHAR(50),
    department               NVARCHAR(200),
    scheme_name_as_reported  NVARCHAR(200),
    scheme_status_in_period  NVARCHAR(200),
    reporting_entity         NVARCHAR(200),
    geo_level_as_reported    NVARCHAR(200),
    geo_name_as_reported     NVARCHAR(200),
    dept_geo_code            NVARCHAR(50),
    district_as_reported     NVARCHAR(200),
    financial_year           NVARCHAR(50),
    period_basis             NVARCHAR(50),
    months_covered           NVARCHAR(50),
    target_measure           NVARCHAR(200),
    target_value             NVARCHAR(50),
    achieved_measure         NVARCHAR(200),
    achieved_value           NVARCHAR(50),
    unit                     NVARCHAR(50),
    value_type               NVARCHAR(50),
    release_status           NVARCHAR(50),
    due_date                 NVARCHAR(50),
    received_date            NVARCHAR(50),
    channel                  NVARCHAR(200),
    is_simulated             NVARCHAR(50)
);
GO

-- 5b. Load the CSV file.
--     TABLOCK takes one lock on the whole table for the load, instead of
--     many small row locks. Faster for a big file (about 46,000 rows here).
BULK INSERT stg.fact_local_annual
FROM '$(DataFolder)\10_fact_local_annual.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', TABLOCK);
GO

-- 5c. Check the row count. Expected: 46137
SELECT COUNT(*) AS local_rows
FROM stg.fact_local_annual;

-- 5d. Rows and schemes per department. Expected 6 rows:
--       department                                                  rows  schemes
--       Energy                                                     6,679    4
--       Food Supplies & Consumer Welfare                          12,770    3
--       Health & Family Welfare                                   12,773    3
--       Housing & Urban Development                                4,521    4
--       Social Security & Empowerment of Persons with Disabilities 8,522    2
--       Tourism                                                      872    3
SELECT department,
       COUNT(*)                    AS row_count,
       COUNT(DISTINCT scheme_code) AS schemes
FROM stg.fact_local_annual
GROUP BY department
ORDER BY department;

-- 5e. First look at data quality (nothing is changed, only counted).
--     Expected release_status: Final 41,342 / Provisional 4,665 / Revised 130.
--     Expected blank achieved_value: 1,654 rows.
--     A blank (NULL) means "not reported"; it is NOT the same as 0.
SELECT release_status,
       COUNT(*) AS row_count
FROM stg.fact_local_annual
GROUP BY release_status
ORDER BY release_status;

SELECT COUNT(*) AS blank_achieved_rows
FROM stg.fact_local_annual
WHERE achieved_value IS NULL;
