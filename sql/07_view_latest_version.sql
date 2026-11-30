/* ============================================================================
   Step 7 - Rule 1: keep only the latest version of each local return
   ----------------------------------------------------------------------------
   Some units sent the same figure more than once: a Provisional row followed
   by a Revised row, or an exact duplicate. This view keeps ONE row per
   scheme + district + level + place + reporting entity + financial year.

   The rule, in order:
     1. A Revised row beats any other row.
     2. Otherwise, the row received last wins.
     3. If still tied, the highest record_id wins (so the result is always the
        same, run after run).

   Why reporting_entity is part of the key: in a DISCOM takeover year the old
   company (for example CESU) and the new one (TPCODL) each send a row for the
   same circle and year. They are two different returns, not two versions of
   one return, so this rule must not merge them. (Whether to add them up is a
   later rule: for a stock such as "consumers as on 31 March", adding both
   would double count.)

   Nothing is deleted. The base table stg.fact_local_annual is untouched;
   the view only hides the older versions.

   Re-run  : safe. CREATE OR ALTER replaces the view if it already exists.
   Needs   : Steps 1-5. No SQLCMD Mode needed for this file.
   ============================================================================ */

USE OISS_Practice;
GO

-- 7a. The view.
--     CTE (Common Table Expression) = a named sub-query, written with WITH.
--     ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...) numbers the rows
--     1, 2, 3 ... inside each group (partition), in the order given.
--     Row number 1 = the version we keep.
--     The columns are listed by name rather than SELECT *, so the view's
--     output never changes silently if the table's columns change.
CREATE OR ALTER VIEW stg.v_fact_local_latest AS
WITH ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY scheme_code, district_as_reported, geo_level_as_reported,
                            geo_name_as_reported, reporting_entity, financial_year
               ORDER BY CASE WHEN release_status = N'Revised' THEN 1 ELSE 2 END,
                        received_date DESC,
                        record_id     DESC
           ) AS version_rank
    FROM stg.fact_local_annual
)
SELECT record_id,
       scheme_code,
       department,
       scheme_name_as_reported,
       scheme_status_in_period,
       reporting_entity,
       geo_level_as_reported,
       geo_name_as_reported,
       dept_geo_code,
       district_as_reported,
       financial_year,
       period_basis,
       months_covered,
       target_measure,
       target_value,
       achieved_measure,
       achieved_value,
       unit,
       value_type,
       release_status,
       due_date,
       received_date,
       channel,
       is_simulated
FROM ranked
WHERE version_rank = 1;
GO

-- 7b. Check the totals. Expected: 46137 rows in the table, 45946 in the view,
--     so 191 rows are set aside.
SELECT (SELECT COUNT(*) FROM stg.fact_local_annual)   AS table_rows,
       (SELECT COUNT(*) FROM stg.v_fact_local_latest) AS view_rows,
       (SELECT COUNT(*) FROM stg.fact_local_annual)
     - (SELECT COUNT(*) FROM stg.v_fact_local_latest) AS rows_set_aside;

-- 7c. Why each of the 191 rows was set aside. Expected:
--       Duplicate of a kept row          61
--       Provisional replaced by Revised 130
--     MAX(...) OVER (PARTITION BY ...) asks "does this group contain a
--     Revised row?" without collapsing the rows the way GROUP BY would.
WITH ranked AS (
    SELECT release_status,
           ROW_NUMBER() OVER (
               PARTITION BY scheme_code, district_as_reported, geo_level_as_reported,
                            geo_name_as_reported, reporting_entity, financial_year
               ORDER BY CASE WHEN release_status = N'Revised' THEN 1 ELSE 2 END,
                        received_date DESC,
                        record_id     DESC
           ) AS version_rank,
           MAX(CASE WHEN release_status = N'Revised' THEN 1 ELSE 0 END) OVER (
               PARTITION BY scheme_code, district_as_reported, geo_level_as_reported,
                            geo_name_as_reported, reporting_entity, financial_year
           ) AS group_has_revised
    FROM stg.fact_local_annual
),
set_aside AS (
    SELECT CASE WHEN group_has_revised = 1 AND release_status = N'Provisional'
                THEN N'Provisional replaced by Revised'
                ELSE N'Duplicate of a kept row'
           END AS reason
    FROM ranked
    WHERE version_rank > 1
)
SELECT reason,
       COUNT(*) AS row_count
FROM set_aside
GROUP BY reason
ORDER BY reason;

-- 7d. Koraput again (same filter as Step 6, B), now through the view.
--     Expected: 18 rows adding up to 237214 - the two Provisional rows of
--     Jeypore and Kundura are gone. Laxmipur's extra digit is still there:
--     that is the next rule (flag outliers), not this one.
SELECT COUNT(*)                                       AS unit_rows,
       SUM(TRY_CAST(achieved_value AS DECIMAL(18,2))) AS unit_total
FROM stg.v_fact_local_latest
WHERE scheme_code          = N'SSE01'
  AND district_as_reported = N'Koraput'
  AND financial_year       = N'2024-25';
