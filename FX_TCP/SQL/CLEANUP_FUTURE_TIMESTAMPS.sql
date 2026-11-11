-- ═══════════════════════════════════════════════════════════════════════════
-- 🧹 CLEANUP SCRIPT: Remove T711L Future Timestamp Records
-- ═══════════════════════════════════════════════════════════════════════════
-- Purpose: Delete all VehicleTracking records where UpdateTime is >5 min in future
-- These are invalid T711L packets that should never have been inserted.
-- ═══════════════════════════════════════════════════════════════════════════

-- ══════════════════════════════════════════════════════════════════════════
-- STEP 1: Preview what will be deleted
-- ══════════════════════════════════════════════════════════════════════════
SELECT 
    COUNT(*) AS RecordsToDelete,
    COUNT(DISTINCT PK_Vehicle) AS AffectedVehicles,
    MIN(UpdateTime) AS EarliestBadTimestamp,
    MAX(UpdateTime) AS LatestBadTimestamp,
    MIN(ServerTime) AS EarliestServerTime,
    MAX(ServerTime) AS LatestServerTime
FROM VehicleTracking
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime);  -- Future timestamps

GO

-- Show sample records that will be deleted
SELECT TOP 10
    PK_Vehicle,
    GpsIMEINumber,
    UpdateTime AS DeviceTime,
    ServerTime AS ActualTime,
    DATEDIFF(HOUR, ServerTime, UpdateTime) AS HoursDifference,
    Latitude,
    Longitude,
    EngineStatus,
    Speed
FROM VehicleTracking
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime)
ORDER BY DATEDIFF(MINUTE, ServerTime, UpdateTime) DESC;

GO

-- ══════════════════════════════════════════════════════════════════════════
-- STEP 2: Backup to a temporary table (OPTIONAL - for safety)
-- ══════════════════════════════════════════════════════════════════════════
/*
IF OBJECT_ID('tempdb..#BackupFutureTimestamps') IS NOT NULL
    DROP TABLE #BackupFutureTimestamps;

SELECT *
INTO #BackupFutureTimestamps
FROM VehicleTracking
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime);

SELECT COUNT(*) AS BackupRecordCount FROM #BackupFutureTimestamps;
*/

GO

-- ══════════════════════════════════════════════════════════════════════════
-- STEP 3: DELETE THE INVALID RECORDS
-- ══════════════════════════════════════════════════════════════════════════
-- ⚠️ UNCOMMENT THE FOLLOWING LINES TO EXECUTE THE DELETE
-- ══════════════════════════════════════════════════════════════════════════

/*
BEGIN TRANSACTION;

DELETE FROM VehicleTracking
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime);

-- Check the result
SELECT @@ROWCOUNT AS DeletedRecords;

-- COMMIT TRANSACTION;  -- Uncomment after verifying the count
-- ROLLBACK TRANSACTION; -- Use this if you want to undo
*/

GO

-- ══════════════════════════════════════════════════════════════════════════
-- STEP 4: Verify cleanup
-- ══════════════════════════════════════════════════════════════════════════
/*
SELECT 
    COUNT(*) AS RemainingFutureRecords
FROM VehicleTracking
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime);

-- Should return 0 if cleanup was successful
*/

GO

-- ══════════════════════════════════════════════════════════════════════════
-- NOTES:
-- ══════════════════════════════════════════════════════════════════════════
-- 1. This script is SAFE by default - it only shows what WOULD be deleted
-- 2. Uncomment STEP 3 to actually perform the deletion
-- 3. The transaction allows you to ROLLBACK if needed
-- 4. Consider running during off-peak hours if dataset is large
-- ══════════════════════════════════════════════════════════════════════════
