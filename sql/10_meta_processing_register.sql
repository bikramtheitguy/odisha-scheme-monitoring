-- Step 10: processing register (C02)
USE OISS_Practice;
GO
IF OBJECT_ID(N'meta.processing_register', N'U') IS NULL
CREATE TABLE meta.processing_register (
    schema_name      NVARCHAR(50)  NOT NULL,
    object_name      NVARCHAR(200) NOT NULL,
    purpose          NVARCHAR(400) NOT NULL,
    legal_route      NVARCHAR(50)  NOT NULL
        CONSTRAINT ck_pr_route CHECK (legal_route IN
            (N'Not personal data', N'Section 7(b) benefit', N'Section 17(2)(b) statistics')),
    owner_department NVARCHAR(200) NOT NULL,
    retention_rule   NVARCHAR(400) NOT NULL,
    is_assumed       BIT  NOT NULL CONSTRAINT df_pr_assumed  DEFAULT (1),
    reviewed_on      DATE NOT NULL CONSTRAINT df_pr_reviewed DEFAULT (CAST(SYSDATETIME() AS DATE)),
    CONSTRAINT pk_processing_register PRIMARY KEY (schema_name, object_name)
);
GO
INSERT INTO meta.processing_register (schema_name, object_name, purpose, legal_route, owner_department, retention_rule)
SELECT N'stg', v.object_name, v.purpose, N'Not personal data', v.owner_department, v.retention_rule
FROM (VALUES
 (N'district',               N'Reference list of districts',                          N'DE&S', N'Keep current list; replace on official change'),
 (N'subdivision',            N'Reference list of sub-divisions',                      N'DE&S', N'Keep current list; replace on official change'),
 (N'block',                  N'Reference list of blocks',                             N'DE&S', N'Keep current list; replace on official change'),
 (N'ulb',                    N'Reference list of urban local bodies',                 N'DE&S', N'Keep current list; replace on official change'),
 (N'geo_alias',              N'Map misspelt or old place names to standard names',    N'DE&S', N'Keep while any source uses the old name'),
 (N'scheme',                 N'Reference list of schemes and their departments',      N'DE&S', N'Keep current list'),
 (N'scheme_version',         N'History of scheme names and periods',                  N'DE&S', N'Keep permanently for comparability'),
 (N'reporting_entity',       N'Reporting bodies (e.g. DISCOMs) with validity dates',  N'DE&S', N'Keep permanently for comparability'),
 (N'bridge_circle_district', N'Split electrical-circle figures across districts',     N'Energy Department', N'Replace when official weights exist'),
 (N'fact_local_annual',      N'Scheme achievements as reported, for monitoring and statistics', N'Source departments; DE&S compiles', N'Keep all versions for reconciliation and audit; review yearly'),
 (N'fact_district_return',   N'District returns used to reconcile local figures',     N'Source departments; DE&S compiles', N'Keep all versions for reconciliation and audit; review yearly'),
 (N'v_fact_local_latest',    N'Latest version of each local record',                  N'DE&S', N'View: holds no data of its own')
) AS v (object_name, purpose, owner_department, retention_rule)
WHERE NOT EXISTS (SELECT 1 FROM meta.processing_register AS p
                  WHERE p.schema_name = N'stg' AND p.object_name = v.object_name);
GO
-- Check 1: expect one row, Not personal data = 12
SELECT legal_route, COUNT(*) AS datasets FROM meta.processing_register GROUP BY legal_route;

-- Check 2: datasets missing from the register; expect 0 rows
SELECT t.TABLE_SCHEMA, t.TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES AS t
WHERE t.TABLE_SCHEMA IN (N'stg', N'dim', N'fact')
  AND NOT EXISTS (SELECT 1 FROM meta.processing_register AS p
                  WHERE p.schema_name = t.TABLE_SCHEMA AND p.object_name = t.TABLE_NAME);