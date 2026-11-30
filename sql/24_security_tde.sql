-- Step 24: encryption at rest with TDE (C04)
-- DO NOT save real passwords in this file. Run a copy in an unsaved tab.
-- Keep the .cer/.pvk files and both passwords OUTSIDE the repo (password manager).
USE master;
GO
-- 24a. Database master key in master (protects the certificate)
IF NOT EXISTS (SELECT 1 FROM sys.symmetric_keys WHERE name = N'##MS_DatabaseMasterKey##')
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = N'<MASTER_KEY_PASSWORD>';
GO
-- 24b. Certificate that protects the database encryption key
IF NOT EXISTS (SELECT 1 FROM sys.certificates WHERE name = N'OISS_TDE_Cert')
    CREATE CERTIFICATE OISS_TDE_Cert WITH SUBJECT = N'OISS practice TDE certificate';
GO
-- 24c. Back up the certificate and private key BEFORE encrypting (run once)
BACKUP CERTIFICATE OISS_TDE_Cert
    TO FILE = N'<BACKUP_FOLDER>\OISS_TDE_Cert.cer'
    WITH PRIVATE KEY (FILE = N'<BACKUP_FOLDER>\OISS_TDE_Cert.pvk',
                      ENCRYPTION BY PASSWORD = N'<PRIVATE_KEY_PASSWORD>');
GO
-- 24d. Database encryption key (AES-256) and switch encryption on
USE OISS_Practice;
GO
IF NOT EXISTS (SELECT 1 FROM sys.dm_database_encryption_keys WHERE database_id = DB_ID())
    CREATE DATABASE ENCRYPTION KEY WITH ALGORITHM = AES_256
        ENCRYPTION BY SERVER CERTIFICATE OISS_TDE_Cert;
GO
ALTER DATABASE OISS_Practice SET ENCRYPTION ON;
GO
-- Check: OISS_Practice should show state 3 (encrypted), AES 256, and a backup date
-- for the certificate. tempdb also appears: SQL Server encrypts it automatically.
SELECT DB_NAME(k.database_id) AS database_name,
       k.encryption_state, k.key_algorithm, k.key_length,
       c.name AS certificate_name, c.pvt_key_last_backup_date
FROM sys.dm_database_encryption_keys AS k
LEFT JOIN master.sys.certificates AS c ON c.thumbprint = k.encryptor_thumbprint;