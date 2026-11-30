-- Step 28: answer-key score (Phase 1 exit check)
-- Needs SQLCMD Mode. Set DataFolder to the folder that holds answer_key\90_answer_key.csv
:setvar DataFolder "C:\oiss_data"

USE OISS_Practice;
GO
-- 28a. Load the answer key (all text)
DROP TABLE IF EXISTS stg.answer_key;
CREATE TABLE stg.answer_key (
    file_name   NVARCHAR(200),
    record_key  NVARCHAR(200),
    scheme_code NVARCHAR(50),
    issue_type  NVARCHAR(100),
    detail      NVARCHAR(MAX)
);
GO
BULK INSERT stg.answer_key
FROM '$(DataFolder)\answer_key\90_answer_key.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', TABLOCK);
GO
-- 28b. Score every planted problem type in the two fact files against the latest run
CREATE OR ALTER VIEW meta.v_dq_answer_key_score AS
WITH ak AS (
    SELECT a.issue_type, a.record_key, p.p1, p.p2, p.p3, p.p4
    FROM stg.answer_key AS a
    CROSS APPLY (SELECT MAX(CASE WHEN s.ordinal = 1 THEN s.value END) AS p1,
                        MAX(CASE WHEN s.ordinal = 2 THEN s.value END) AS p2,
                        MAX(CASE WHEN s.ordinal = 3 THEN s.value END) AS p3,
                        MAX(CASE WHEN s.ordinal = 4 THEN s.value END) AS p4
                 FROM STRING_SPLIT(a.record_key, N'|', 1) AS s) AS p
    WHERE a.file_name IN (N'10_fact_local_annual.csv', N'11_fact_district_return.csv')
),
scored AS (
    SELECT ak.issue_type,
           CASE WHEN ak.issue_type IN (N'part-year-period', N'definition-change')
                     THEN N'Documented note, not a row rule'
                WHEN ak.issue_type IN (N'revision', N'exact-duplicate')
                     THEN N'Older version set aside (DQ01)'
                WHEN ak.issue_type = N'district-spelling-inconsistent'
                     THEN N'Standardised through the alias list'
                WHEN ak.issue_type IN (N'missing-submission', N'not-yet-received')
                     THEN N'Gap found (DQ05)'
                WHEN ak.issue_type = N'missing-district-return'
                     THEN N'Gap found (DQ12)'
                ELSE N'Row flagged' END AS method,
           CASE
             WHEN ak.issue_type IN (N'part-year-period', N'definition-change') THEN NULL
             WHEN ak.issue_type IN (N'revision', N'exact-duplicate') THEN
                  CASE WHEN EXISTS (
                      SELECT 1 FROM stg.fact_local_annual AS k
                      JOIN meta.v_dq_result_latest AS s
                        ON s.rule_id = N'DQ01'
                       AND s.scheme_code = k.scheme_code AND s.financial_year = k.financial_year
                       AND s.geo_level_as_reported = k.geo_level_as_reported
                       AND s.district_as_reported = k.district_as_reported
                       AND s.geo_name_as_reported = k.geo_name_as_reported
                      WHERE k.record_id = ak.record_key) THEN 1 ELSE 0 END
             WHEN ak.issue_type = N'district-spelling-inconsistent' THEN
                  CASE WHEN EXISTS (SELECT 1 FROM stg.geo_resolved AS g
                                    WHERE g.record_id = ak.record_key AND g.unit_id IS NOT NULL)
                       THEN 1 ELSE 0 END
             WHEN ak.issue_type IN (N'missing-submission', N'not-yet-received') THEN
                  CASE WHEN EXISTS (
                      SELECT 1 FROM meta.v_dq_result_latest AS m
                      WHERE m.rule_id = N'DQ05'
                        AND m.scheme_code = ak.p1 AND m.geo_level_as_reported = ak.p2
                        AND m.financial_year = REPLACE(ak.p4, N'FY ', N'')
                        AND (m.geo_name_as_reported = ak.p3
                             OR EXISTS (SELECT 1 FROM stg.geo_alias AS al
                                        WHERE al.alias = ak.p3 AND al.canonical_name = m.geo_name_as_reported)
                             OR EXISTS (SELECT 1 FROM stg.block AS b
                                        WHERE b.block_name_in_source = ak.p3 AND b.block_name = m.geo_name_as_reported)))
                       THEN 1 ELSE 0 END
             WHEN ak.issue_type = N'missing-district-return' THEN
                  CASE WHEN EXISTS (
                      SELECT 1 FROM meta.v_dq_result_latest AS m
                      WHERE m.rule_id = N'DQ12' AND m.detail = N'District return not received'
                        AND m.scheme_code = ak.p1
                        AND m.financial_year = REPLACE(ak.p3, N'FY ', N'')
                        AND (m.geo_name_as_reported = ak.p2
                             OR EXISTS (SELECT 1 FROM stg.geo_alias AS al
                                        WHERE al.alias = ak.p2 AND al.canonical_name = m.geo_name_as_reported)))
                       THEN 1 ELSE 0 END
             ELSE CASE WHEN EXISTS (SELECT 1 FROM meta.v_dq_result_latest AS x
                                    WHERE x.record_id = ak.record_key) THEN 1 ELSE 0 END
           END AS caught
    FROM ak
)
SELECT issue_type, method,
       COUNT(*) AS planted,
       SUM(caught) AS caught,
       CAST(ROUND(100.0 * SUM(caught) / NULLIF(COUNT(caught), 0), 1) AS DECIMAL(5,1)) AS caught_pct
FROM scored
GROUP BY issue_type, method;
GO
-- Check 1: expect 10388 answer-key rows loaded
SELECT COUNT(*) AS answer_key_rows FROM stg.answer_key;

-- Check 2: score by problem type (27 rows)
SELECT * FROM meta.v_dq_answer_key_score ORDER BY caught_pct, issue_type;

-- Check 3: expect 25 types scored, 2685 planted, 2498 caught (93.0%), 0 types with nothing caught
SELECT COUNT(caught) AS types_scored,
       SUM(CASE WHEN caught IS NOT NULL THEN planted END) AS planted_scored,
       SUM(caught) AS caught,
       CAST(ROUND(100.0 * SUM(caught) / SUM(CASE WHEN caught IS NOT NULL THEN planted END), 1)
            AS DECIMAL(5,1)) AS caught_pct,
       SUM(CASE WHEN caught = 0 THEN 1 ELSE 0 END) AS types_with_nothing_caught
FROM meta.v_dq_answer_key_score;
