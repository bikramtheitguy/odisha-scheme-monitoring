-- Step 9: data classification register (C01)
-- Tiers follow OSDP 2026 as reported in the press.
USE OISS_Practice;
GO
IF OBJECT_ID(N'meta.data_classification', N'U') IS NULL
CREATE TABLE meta.data_classification (
    schema_name      NVARCHAR(50)  NOT NULL,
    object_name      NVARCHAR(200) NOT NULL,
    column_name      NVARCHAR(200) NOT NULL,
    access_tier      NVARCHAR(50)  NOT NULL
        CONSTRAINT ck_dc_tier CHECK (access_tier IN (N'Open', N'Registered', N'Restricted')),
    is_personal_data BIT NOT NULL CONSTRAINT df_dc_personal DEFAULT (0),
    reason           NVARCHAR(400) NULL,
    reviewed_on      DATE NOT NULL CONSTRAINT df_dc_reviewed DEFAULT (CAST(SYSDATETIME() AS DATE)),
    CONSTRAINT pk_data_classification PRIMARY KEY (schema_name, object_name, column_name)
);
GO
-- 9a. Add any new column as Restricted (default deny)
INSERT INTO meta.data_classification (schema_name, object_name, column_name, access_tier, reason)
SELECT c.TABLE_SCHEMA, c.TABLE_NAME, c.COLUMN_NAME, N'Restricted', N'Default: not yet reviewed'
FROM INFORMATION_SCHEMA.COLUMNS AS c
WHERE c.TABLE_SCHEMA IN (N'stg', N'dim', N'fact')
  AND NOT EXISTS (SELECT 1 FROM meta.data_classification AS d
                  WHERE d.schema_name = c.TABLE_SCHEMA
                    AND d.object_name = c.TABLE_NAME
                    AND d.column_name = c.COLUMN_NAME);
-- 9c. Remove entries for columns that no longer exist
DELETE d
FROM meta.data_classification AS d
WHERE NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS AS c
                  WHERE c.TABLE_SCHEMA = d.schema_name
                    AND c.TABLE_NAME   = d.object_name
                    AND c.COLUMN_NAME  = d.column_name);
-- 9b. Review decisions (our assumption, not from the policy text)
UPDATE meta.data_classification
SET access_tier = N'Open', reason = N'Public reference list: geography, schemes, DISCOMs'
WHERE reason = N'Default: not yet reviewed'
  AND object_name IN (N'district', N'subdivision', N'block', N'ulb', N'geo_alias',
                      N'scheme', N'scheme_version', N'reporting_entity');

UPDATE meta.data_classification
SET reason = N'Unvalidated as-reported figures: provisional values and known errors'
WHERE reason = N'Default: not yet reviewed'
  AND object_name IN (N'fact_local_annual', N'fact_district_return', N'v_fact_local_latest');

UPDATE meta.data_classification
SET reason = N'Illustrative allocation weights, not official'
WHERE reason = N'Default: not yet reviewed'
  AND object_name = N'bridge_circle_district';
GO
-- Check: expect Open 76, Restricted 74 (150 columns, 0 personal data)
SELECT access_tier, COUNT(*) AS columns, SUM(CAST(is_personal_data AS INT)) AS personal
FROM meta.data_classification
GROUP BY access_tier;