-- Step 23: saved results per run, and the department scorecard (C03)
-- After every data load run: EXEC meta.usp_run_dq;
USE OISS_Practice;
GO
-- 23a. Run log
IF OBJECT_ID(N'meta.dq_run', N'U') IS NULL
CREATE TABLE meta.dq_run (
    run_id       INT IDENTITY(1,1) NOT NULL CONSTRAINT pk_dq_run PRIMARY KEY,
    run_at       DATETIME2(0)  NOT NULL CONSTRAINT df_dq_run_at DEFAULT (SYSDATETIME()),
    run_by       NVARCHAR(128) NOT NULL CONSTRAINT df_dq_run_by DEFAULT (SUSER_SNAME()),
    rows_checked INT NULL,
    flags        INT NULL,
    errors       INT NULL,
    warnings     INT NULL
);
GO
-- 23b. Saved results, one set per run
IF OBJECT_ID(N'meta.dq_result', N'U') IS NULL
CREATE TABLE meta.dq_result (
    run_id                INT NOT NULL CONSTRAINT fk_dq_result_run REFERENCES meta.dq_run (run_id),
    rule_id               NVARCHAR(10)  NOT NULL,
    rule_name             NVARCHAR(200) NOT NULL,
    dimension             NVARCHAR(50)  NOT NULL,
    severity              NVARCHAR(20)  NOT NULL,
    record_id             NVARCHAR(50)  NULL,
    scheme_code           NVARCHAR(50)  NULL,
    department            NVARCHAR(200) NULL,
    financial_year        NVARCHAR(50)  NULL,
    geo_level_as_reported NVARCHAR(200) NULL,
    district_as_reported  NVARCHAR(200) NULL,
    district_id           NVARCHAR(50)  NULL,
    geo_name_as_reported  NVARCHAR(200) NULL,
    detail                NVARCHAR(400) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'ix_dq_result_run' AND object_id = OBJECT_ID(N'meta.dq_result'))
CREATE INDEX ix_dq_result_run ON meta.dq_result (run_id, record_id) INCLUDE (severity, rule_id);
GO
-- 23c. One command: refresh the resolver, run all rules, save the results
CREATE OR ALTER PROCEDURE meta.usp_run_dq AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    EXEC stg.usp_refresh_geo_resolved;
    BEGIN TRANSACTION;
        INSERT INTO meta.dq_run (rows_checked)
        SELECT COUNT(*) FROM stg.v_fact_local_latest;
        DECLARE @run_id INT = SCOPE_IDENTITY();

        INSERT INTO meta.dq_result (run_id, rule_id, rule_name, dimension, severity, record_id,
                                    scheme_code, department, financial_year, geo_level_as_reported,
                                    district_as_reported, district_id, geo_name_as_reported, detail)
        SELECT @run_id, rule_id, rule_name, dimension, severity, record_id,
               scheme_code, department, financial_year, geo_level_as_reported,
               district_as_reported, district_id, geo_name_as_reported, detail
        FROM meta.v_dq_results;

        UPDATE meta.dq_run
        SET flags    = (SELECT COUNT(*) FROM meta.dq_result WHERE run_id = @run_id),
            errors   = (SELECT COUNT(*) FROM meta.dq_result WHERE run_id = @run_id AND severity = N'Error'),
            warnings = (SELECT COUNT(*) FROM meta.dq_result WHERE run_id = @run_id AND severity = N'Warning')
        WHERE run_id = @run_id;
    COMMIT TRANSACTION;
    SELECT @run_id AS run_id;
END
GO
-- 23d. Results of the latest run
CREATE OR ALTER VIEW meta.v_dq_result_latest AS
SELECT r.*
FROM meta.dq_result AS r
WHERE r.run_id = (SELECT MAX(run_id) FROM meta.dq_run);
GO
-- 23e. Scorecard by department (latest run)
CREATE OR ALTER VIEW meta.v_dq_scorecard_department AS
WITH lat AS (
    SELECT l.record_id, s.department, l.received_date, l.due_date
    FROM stg.v_fact_local_latest AS l
    JOIN stg.scheme AS s ON s.scheme_code = l.scheme_code
),
fl AS (
    SELECT record_id, MAX(CASE WHEN severity = N'Error' THEN 1 ELSE 0 END) AS has_error
    FROM meta.v_dq_result_latest
    WHERE record_id IS NOT NULL
    GROUP BY record_id
),
gaps AS (
    SELECT department,
           SUM(CASE WHEN rule_id = N'DQ05' THEN 1 ELSE 0 END) AS missing_returns,
           SUM(CASE WHEN rule_id = N'DQ12' THEN 1 ELSE 0 END) AS district_return_issues
    FROM meta.v_dq_result_latest
    GROUP BY department
)
SELECT lat.department,
       COUNT(*) AS returns_checked,
       SUM(CASE WHEN fl.has_error = 1 THEN 1 ELSE 0 END) AS rows_with_error,
       SUM(CASE WHEN fl.has_error = 0 THEN 1 ELSE 0 END) AS rows_warning_only,
       SUM(CASE WHEN fl.record_id IS NULL THEN 1 ELSE 0 END) AS rows_clean,
       CAST(ROUND(100.0 * (COUNT(*) - SUM(CASE WHEN fl.has_error = 1 THEN 1 ELSE 0 END))
                  / COUNT(*), 1) AS DECIMAL(5,1)) AS error_free_pct,
       CAST(ROUND(100.0 * SUM(CASE WHEN TRY_CAST(lat.received_date AS DATE)
                                        <= TRY_CAST(lat.due_date AS DATE) THEN 1 ELSE 0 END)
                  / NULLIF(COUNT(lat.received_date), 0), 1) AS DECIMAL(5,1)) AS on_time_pct,
       MAX(g.missing_returns) AS missing_returns,
       MAX(g.district_return_issues) AS district_return_issues
FROM lat
LEFT JOIN fl ON fl.record_id = lat.record_id
LEFT JOIN gaps AS g ON g.department = lat.department
GROUP BY lat.department;
GO
-- Check 1: run everything once (returns the run number)
EXEC meta.usp_run_dq;

-- Check 2: expect rows_checked 45946, flags 4538, errors 1327, warnings 3211
SELECT run_id, run_at, run_by, rows_checked, flags, errors, warnings
FROM meta.dq_run ORDER BY run_id DESC;

-- Check 3: the scorecard (expected values in the message)
SELECT * FROM meta.v_dq_scorecard_department ORDER BY department;