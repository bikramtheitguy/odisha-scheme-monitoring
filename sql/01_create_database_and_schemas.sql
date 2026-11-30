/* ============================================================================
   Step 1 - Create the practice database and its three schemas
   ----------------------------------------------------------------------------
   Project : Odisha scheme monitoring - practice project (SIMULATED data)
   Engine  : SQL Server 2025, Developer edition (free, non-production use)
   Run in  : SSMS (SQL Server Management Studio), connected to your instance
   Re-run  : safe. Every statement checks first, so nothing is created twice.

   What is a schema? A named folder inside a database. This project uses three:
     stg  = staging    : raw copies of the CSV files, every column kept as text
     dim  = dimensions : cleaned master lists (districts, blocks, ULBs, schemes)
     fact = facts      : cleaned numbers (targets, achievements) linked to masters
   ============================================================================ */

-- 1a. Create the database only if it does not exist yet.
--     DB_ID() returns NULL when no database has that name.
IF DB_ID(N'OISS_Practice') IS NULL
    CREATE DATABASE OISS_Practice;
GO

-- 1b. SIMPLE recovery model: the transaction log is cleared automatically.
--     Fine for a practice database, because everything can be reloaded from
--     the CSV files. A production database would usually use FULL recovery
--     with regular log backups.
ALTER DATABASE OISS_Practice SET RECOVERY SIMPLE;
GO

USE OISS_Practice;
GO

-- 1c. Create the schemas only if they are missing.
--     CREATE SCHEMA must be the only statement in its batch, so it is wrapped
--     in EXEC (...), which runs it as a separate mini-batch.
IF SCHEMA_ID(N'stg')  IS NULL EXEC (N'CREATE SCHEMA stg');
IF SCHEMA_ID(N'dim')  IS NULL EXEC (N'CREATE SCHEMA dim');
IF SCHEMA_ID(N'fact') IS NULL EXEC (N'CREATE SCHEMA fact');
GO

-- 1d. Check. Expected: 3 rows - dim, fact, stg.
SELECT name AS schema_name
FROM sys.schemas
WHERE name IN (N'stg', N'dim', N'fact')
ORDER BY name;
