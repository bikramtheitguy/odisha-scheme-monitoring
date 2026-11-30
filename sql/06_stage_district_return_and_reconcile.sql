/* ============================================================================
   Step 6 - Stage the district returns (file 11_fact_district_return.csv)
            and run the first reconciliation
   ----------------------------------------------------------------------------
   A district return is the district office's own total for a scheme and year.
   Reconciliation = checking that this total agrees with the sum of the block
   and ULB rows for the same district (Step 5), and explaining every gap.

   Re-run  : safe. The table is dropped and reloaded.
   Before running: turn on SQLCMD Mode (Query menu > SQLCMD Mode) and set
   DataFolder below - see the notes at the top of 02_stage_district.sql.
   ============================================================================ */

:setvar DataFolder "C:\oiss_data"

USE OISS_Practice;
GO

-- 6a. Staging table (all text, 17 columns).
DROP TABLE IF EXISTS stg.fact_district_return;
CREATE TABLE stg.fact_district_return (
    record_id                NVARCHAR(50),
    scheme_code              NVARCHAR(50),
    department               NVARCHAR(200),
    scheme_name_as_reported  NVARCHAR(200),
    district_as_reported     NVARCHAR(200),
    financial_year           NVARCHAR(50),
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
    is_simulated             NVARCHAR(50)
);
GO

-- 6b. Load the CSV file.
BULK INSERT stg.fact_district_return
FROM '$(DataFolder)\11_fact_district_return.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', TABLOCK);
GO

-- 6c. Check. Expected: 4149 rows, from 5 departments
--     (Tourism sends no district returns in this dataset).
SELECT COUNT(*) AS district_return_rows
FROM stg.fact_district_return;

SELECT department,
       COUNT(*) AS row_count
FROM stg.fact_district_return
GROUP BY department
ORDER BY department;

-- 6d. Reconciliation example: Koraput district, scheme SSE01
--     (Madhu Babu Pension Yojana, pensioners paid), FY 2024-25.
--     TRY_CAST turns text into a number, and gives NULL instead of an error
--     if the text is not a valid number.

-- A: the district's own total. Expected: 141968
SELECT achieved_value AS district_total
FROM stg.fact_district_return
WHERE scheme_code          = N'SSE01'
  AND district_as_reported = N'Koraput'
  AND financial_year       = N'2024-25';

-- B: the block and ULB rows added up. Expected: 20 rows, adding up to 251819
SELECT COUNT(*)                                       AS unit_rows,
       SUM(TRY_CAST(achieved_value AS DECIMAL(18,2))) AS unit_total
FROM stg.fact_local_annual
WHERE scheme_code          = N'SSE01'
  AND district_as_reported = N'Koraput'
  AND financial_year       = N'2024-25';

-- C: the 20 rows behind B, to explain the gap.
SELECT geo_level_as_reported,
       geo_name_as_reported,
       release_status,
       achieved_value,
       received_date,
       record_id
FROM stg.fact_local_annual
WHERE scheme_code          = N'SSE01'
  AND district_as_reported = N'Koraput'
  AND financial_year       = N'2024-25'
ORDER BY geo_level_as_reported, geo_name_as_reported, release_status;

/* What the 20 rows show (B 251,819 vs A 141,968):
     1. Jeypore and Kundura blocks each sent a Provisional AND a Revised row.
        Adding both counts them twice: drop the two Provisional rows
        (10,139 + 4,466 = 14,605)                          -> 237,214
     2. Laxmipur block reported 105,750: an extra digit (the true value in
        the answer key is 10,575). Difference 95,175       -> 142,039
     3. The remaining 71 is timing: the district total used the Provisional
        figures (Revised minus Provisional = +95 - 24 = +71).
   Koraput, Kotpad and Jeypore each appear twice - once as a block and once
   as a ULB. These are different places with the same name, NOT duplicates.
   Lesson: the geography key must be district + level + name, not name alone. */
