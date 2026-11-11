-- ═══════════════════════════════════════════════════════════════════════════
-- 🧹 CLEANUP: Remove Future Timestamps from ALL Databases
-- ═══════════════════════════════════════════════════════════════════════════
-- Target Tables:
--   1. VehicleTracking (main real-time database)
--   2. 3rdEye.dbo.DeviceData (3rd Eye database)
--   3. [LatestMonthlyDB].dbo.DeviceData (monthly archive database)
-- 
-- Removes records where UpdateTime/DeviceTime is >5 minutes ahead of ServerTime
-- ═══════════════════════════════════════════════════════════════════════════

USE [VTS_DB];  -- Replace with your main database name
GO

-- ═══════════════════════════════════════════════════════════════════════════
-- PART 1: MAIN DATABASE - VehicleTracking
-- ═══════════════════════════════════════════════════════════════════════════

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '📊 PART 1: Main VehicleTracking Table';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';

-- Preview
SELECT 
    'VehicleTracking' AS TableName,
    COUNT(*) AS RecordsToDelete,
    COUNT(DISTINCT PK_Vehicle) AS AffectedVehicles,
    COUNT(DISTINCT GpsIMEINumber) AS AffectedIMEIs,
    MIN(UpdateTime) AS EarliestBadTime,
    MAX(UpdateTime) AS LatestBadTime,
    MIN(ServerTime) AS EarliestServerTime,
    MAX(ServerTime) AS LatestServerTime
FROM VehicleTracking
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime);

PRINT '';
PRINT '-- Sample records from VehicleTracking:';
SELECT TOP 10
    PK_Vehicle,
    GpsIMEINumber,
    UpdateTime,
    ServerTime,
    DATEDIFF(HOUR, ServerTime, UpdateTime) AS HoursDiff,
    Latitude,
    Longitude
FROM VehicleTracking
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime)
ORDER BY DATEDIFF(MINUTE, ServerTime, UpdateTime) DESC;

GO

-- ═══════════════════════════════════════════════════════════════════════════
-- PART 2: 3RD EYE DATABASE - DeviceData
-- ═══════════════════════════════════════════════════════════════════════════

PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '📊 PART 2: 3rdEye Database - DeviceData Table';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';

-- Check if 3rdEye database exists
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = '3rdEye')
BEGIN
    -- Preview
    SELECT 
        '3rdEye.DeviceData' AS TableName,
        COUNT(*) AS RecordsToDelete,
        COUNT(DISTINCT IMEI) AS AffectedIMEIs,
        MIN(DeviceTime) AS EarliestBadTime,
        MAX(DeviceTime) AS LatestBadTime,
        MIN(ServerTime) AS EarliestServerTime,
        MAX(ServerTime) AS LatestServerTime
    FROM [3rdEye].[dbo].[DeviceData]
    WHERE DeviceTime > DATEADD(MINUTE, 5, ServerTime);

    PRINT '';
    PRINT '-- Sample records from 3rdEye.DeviceData:';
    SELECT TOP 10
        IMEI,
        DeviceTime,
        ServerTime,
        DATEDIFF(HOUR, ServerTime, DeviceTime) AS HoursDiff,
        Latitude,
        Longitude,
        Speed
    FROM [3rdEye].[dbo].[DeviceData]
    WHERE DeviceTime > DATEADD(MINUTE, 5, ServerTime)
    ORDER BY DATEDIFF(MINUTE, ServerTime, DeviceTime) DESC;
END
ELSE
BEGIN
    PRINT '⚠️ WARNING: 3rdEye database not found!';
    PRINT '   If database name is different, update the script.';
END

GO

-- ═══════════════════════════════════════════════════════════════════════════
-- PART 3: MONTHLY ARCHIVE DATABASE - DeviceData
-- ═══════════════════════════════════════════════════════════════════════════

PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '📊 PART 3: Monthly Archive Database - DeviceData Table';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';

-- ⚠️ UPDATE THIS: Replace with your actual monthly database name
-- Examples: VTS_2024_10, VTS_Archive_October_2024, etc.
DECLARE @MonthlyDB NVARCHAR(128) = 'VTS_2024_10';  -- ⚠️ CHANGE THIS!

IF EXISTS (SELECT 1 FROM sys.databases WHERE name = @MonthlyDB)
BEGIN
    DECLARE @MonthlySQL NVARCHAR(MAX);
    
    -- Preview
    SET @MonthlySQL = N'
    SELECT 
        ''' + @MonthlyDB + '.DeviceData'' AS TableName,
        COUNT(*) AS RecordsToDelete,
        COUNT(DISTINCT IMEI) AS AffectedIMEIs,
        MIN(DeviceTime) AS EarliestBadTime,
        MAX(DeviceTime) AS LatestBadTime,
        MIN(ServerTime) AS EarliestServerTime,
        MAX(ServerTime) AS LatestServerTime
    FROM [' + @MonthlyDB + '].[dbo].[DeviceData]
    WHERE DeviceTime > DATEADD(MINUTE, 5, ServerTime);';
    
    EXEC sp_executesql @MonthlySQL;

    PRINT '';
    PRINT '-- Sample records from ' + @MonthlyDB + '.DeviceData:';
    
    SET @MonthlySQL = N'
    SELECT TOP 10
        IMEI,
        DeviceTime,
        ServerTime,
        DATEDIFF(HOUR, ServerTime, DeviceTime) AS HoursDiff,
        Latitude,
        Longitude,
        Speed
    FROM [' + @MonthlyDB + '].[dbo].[DeviceData]
    WHERE DeviceTime > DATEADD(MINUTE, 5, ServerTime)
    ORDER BY DATEDIFF(MINUTE, ServerTime, DeviceTime) DESC;';
    
    EXEC sp_executesql @MonthlySQL;
END
ELSE
BEGIN
    PRINT '⚠️ WARNING: Monthly database [' + @MonthlyDB + '] not found!';
    PRINT '   Update @MonthlyDB variable with correct database name.';
    PRINT '   Available databases:';
    SELECT name FROM sys.databases WHERE name LIKE 'VTS%' ORDER BY name;
END

GO

-- ═══════════════════════════════════════════════════════════════════════════
-- ═══════════════════════════════════════════════════════════════════════════
--                           ⚠️ DELETION SECTION ⚠️
--                        UNCOMMENT TO EXECUTE DELETE
-- ═══════════════════════════════════════════════════════════════════════════
-- ═══════════════════════════════════════════════════════════════════════════

/*

PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '🗑️  STARTING DELETION PROCESS';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';

-- ─────────────────────────────────────────────────────────────────────────
-- DELETE 1: Main VehicleTracking
-- ─────────────────────────────────────────────────────────────────────────
PRINT '🗑️  Deleting from VehicleTracking...';

BEGIN TRANSACTION DeleteVehicleTracking;

DELETE FROM VehicleTracking
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime);

DECLARE @VT_Deleted INT = @@ROWCOUNT;
PRINT '   ✅ Deleted ' + CAST(@VT_Deleted AS VARCHAR(10)) + ' records from VehicleTracking';

-- COMMIT TRANSACTION DeleteVehicleTracking;  -- ⚠️ Uncomment to commit
ROLLBACK TRANSACTION DeleteVehicleTracking;  -- ⚠️ Comment out after testing
PRINT '   ⚠️  Transaction ROLLED BACK (remove this line to commit)';

GO

-- ─────────────────────────────────────────────────────────────────────────
-- DELETE 2: 3rdEye.DeviceData
-- ─────────────────────────────────────────────────────────────────────────
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = '3rdEye')
BEGIN
    PRINT '';
    PRINT '🗑️  Deleting from 3rdEye.DeviceData...';

    BEGIN TRANSACTION Delete3rdEye;

    DELETE FROM [3rdEye].[dbo].[DeviceData]
    WHERE DeviceTime > DATEADD(MINUTE, 5, ServerTime);

    DECLARE @3E_Deleted INT = @@ROWCOUNT;
    PRINT '   ✅ Deleted ' + CAST(@3E_Deleted AS VARCHAR(10)) + ' records from 3rdEye.DeviceData';

    -- COMMIT TRANSACTION Delete3rdEye;  -- ⚠️ Uncomment to commit
    ROLLBACK TRANSACTION Delete3rdEye;  -- ⚠️ Comment out after testing
    PRINT '   ⚠️  Transaction ROLLED BACK (remove this line to commit)';
END
ELSE
BEGIN
    PRINT '⚠️  Skipping 3rdEye - database not found';
END

GO

-- ─────────────────────────────────────────────────────────────────────────
-- DELETE 3: Monthly Archive DeviceData
-- ─────────────────────────────────────────────────────────────────────────
DECLARE @MonthlyDB NVARCHAR(128) = 'VTS_2024_10';  -- ⚠️ CHANGE THIS!

IF EXISTS (SELECT 1 FROM sys.databases WHERE name = @MonthlyDB)
BEGIN
    PRINT '';
    PRINT '🗑️  Deleting from ' + @MonthlyDB + '.DeviceData...';

    DECLARE @DeleteMonthlySQL NVARCHAR(MAX) = N'
    BEGIN TRANSACTION DeleteMonthly;

    DELETE FROM [' + @MonthlyDB + '].[dbo].[DeviceData]
    WHERE DeviceTime > DATEADD(MINUTE, 5, ServerTime);

    SELECT @@ROWCOUNT AS DeletedRecords;
    
    -- COMMIT TRANSACTION DeleteMonthly;  -- ⚠️ Uncomment to commit
    ROLLBACK TRANSACTION DeleteMonthly;  -- ⚠️ Comment out after testing
    ';
    
    EXEC sp_executesql @DeleteMonthlySQL;
    PRINT '   ⚠️  Transaction ROLLED BACK (remove this line to commit)';
END
ELSE
BEGIN
    PRINT '⚠️  Skipping monthly archive - database [' + @MonthlyDB + '] not found';
END

GO

PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '✅ DELETION COMPLETE';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT '⚠️  NOTE: All transactions are currently ROLLED BACK for safety.';
PRINT '   To commit the changes:';
PRINT '   1. Review the deleted record counts';
PRINT '   2. Comment out all ROLLBACK lines';
PRINT '   3. Uncomment all COMMIT lines';
PRINT '   4. Re-run this section';
PRINT '';

*/

GO

-- ═══════════════════════════════════════════════════════════════════════════
-- VERIFICATION QUERIES (Run after deletion)
-- ═══════════════════════════════════════════════════════════════════════════

/*

PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '🔍 VERIFICATION - Checking for remaining future timestamps';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';

-- Check VehicleTracking
SELECT 
    'VehicleTracking' AS TableName,
    COUNT(*) AS RemainingFutureRecords
FROM VehicleTracking
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime);

-- Check 3rdEye
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = '3rdEye')
BEGIN
    SELECT 
        '3rdEye.DeviceData' AS TableName,
        COUNT(*) AS RemainingFutureRecords
    FROM [3rdEye].[dbo].[DeviceData]
    WHERE DeviceTime > DATEADD(MINUTE, 5, ServerTime);
END

-- Check Monthly Archive
DECLARE @MonthlyDB NVARCHAR(128) = 'VTS_2024_10';  -- ⚠️ CHANGE THIS!
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = @MonthlyDB)
BEGIN
    DECLARE @VerifySQL NVARCHAR(MAX) = N'
    SELECT 
        ''' + @MonthlyDB + '.DeviceData'' AS TableName,
        COUNT(*) AS RemainingFutureRecords
    FROM [' + @MonthlyDB + '].[dbo].[DeviceData]
    WHERE DeviceTime > DATEADD(MINUTE, 5, ServerTime);';
    
    EXEC sp_executesql @VerifySQL;
END

PRINT '';
PRINT '✅ All counts should be 0 if cleanup was successful!';
PRINT '';

*/

GO

-- ═══════════════════════════════════════════════════════════════════════════
-- NOTES & INSTRUCTIONS
-- ═══════════════════════════════════════════════════════════════════════════

PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '📝 INSTRUCTIONS:';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '1. Review the preview counts above';
PRINT '2. Update @MonthlyDB variable with your actual monthly database name';
PRINT '3. Uncomment the DELETION SECTION to execute deletes';
PRINT '4. First run with ROLLBACK (safe mode) to see counts';
PRINT '5. If counts look good:';
PRINT '   - Comment out ROLLBACK lines';
PRINT '   - Uncomment COMMIT lines';
PRINT '   - Re-run to permanently delete';
PRINT '6. Run VERIFICATION section to confirm cleanup';
PRINT '';
PRINT '⚠️  SAFETY: All deletes are wrapped in transactions';
PRINT '⚠️  DEFAULT: All transactions ROLLBACK (safe for testing)';
PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
