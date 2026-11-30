USE OISS_Practice;
GO
IF SCHEMA_ID(N'meta')  IS NULL EXEC (N'CREATE SCHEMA meta');
IF SCHEMA_ID(N'wf')    IS NULL EXEC (N'CREATE SCHEMA wf');
IF SCHEMA_ID(N'audit') IS NULL EXEC (N'CREATE SCHEMA audit');
GO
-- Check: expect 6 rows
SELECT name FROM sys.schemas
WHERE name IN (N'stg', N'dim', N'fact', N'meta', N'wf', N'audit')
ORDER BY name;