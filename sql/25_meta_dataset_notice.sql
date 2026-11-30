-- Step 25: simulated-data notice (C18)
-- One row that every report page and export reads, so the wording lives in one place.
USE OISS_Practice;
GO
IF OBJECT_ID(N'meta.dataset_notice', N'U') IS NULL
CREATE TABLE meta.dataset_notice (
    notice_id  INT            NOT NULL CONSTRAINT pk_dataset_notice PRIMARY KEY,
    short_text NVARCHAR(200)  NOT NULL,
    full_text  NVARCHAR(1000) NOT NULL,
    updated_on DATE           NOT NULL CONSTRAINT df_dataset_notice_updated
                                       DEFAULT (CAST(SYSDATETIME() AS DATE))
);
GO
IF NOT EXISTS (SELECT 1 FROM meta.dataset_notice WHERE notice_id = 1)
INSERT INTO meta.dataset_notice (notice_id, short_text, full_text)
VALUES (1,
    N'SIMULATED DATA - not official figures',
    N'Every number, date, ID and beneficiary record in this project is simulated for learning and portfolio use. Place and scheme names are real and come from public sources. Not affiliated with or endorsed by the Government of Odisha, DE&S or the World Bank. Do not quote any figure as official data.');
GO
-- Check 1: the notice (expect 1 row)
SELECT notice_id, short_text, updated_on FROM meta.dataset_notice;

-- Check 2: every staged row is marked simulated (expect 0 and 0)
SELECT (SELECT COUNT(*) FROM stg.fact_local_annual
        WHERE is_simulated IS NULL OR is_simulated <> N'TRUE') AS local_not_marked,
       (SELECT COUNT(*) FROM stg.fact_district_return
        WHERE is_simulated IS NULL OR is_simulated <> N'TRUE') AS district_not_marked;