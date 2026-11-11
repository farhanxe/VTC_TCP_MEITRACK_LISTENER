-- ═══════════════════════════════════════════════════════════════════════════
-- Simple query to identify and delete future timestamps from DeviceData
-- ═══════════════════════════════════════════════════════════════════════════

-- STEP 1: IDENTIFY (Preview what will be deleted)
-- ═══════════════════════════════════════════════════════════════════════════
SELECT 
    COUNT(*) AS RecordsToDelete,
    MIN(UpdateTime) AS EarliestBadTime,
    MAX(UpdateTime) AS LatestBadTime
FROM DeviceData
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime);

-- Show sample records
SELECT TOP 20
    PK_RowData,
    GpsIMEINumber,
    UpdateTime,
    ServerTime,
    DATEDIFF(HOUR, ServerTime, UpdateTime) AS HoursDiff,
    Latitude,
    Longitude
FROM DeviceData
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime)
ORDER BY UpdateTime DESC;

-- ═══════════════════════════════════════════════════════════════════════════
-- STEP 2: DELETE (Uncomment to execute)
-- ═══════════════════════════════════════════════════════════════════════════

/*
BEGIN TRANSACTION;

DELETE FROM DeviceData
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime);

SELECT @@ROWCOUNT AS DeletedRecords;

-- COMMIT TRANSACTION;  -- Uncomment to commit
-- ROLLBACK TRANSACTION; -- Use this to undo
*/

-- ═══════════════════════════════════════════════════════════════════════════
-- STEP 3: VERIFY (Run after delete - should return 0)
-- ═══════════════════════════════════════════════════════════════════════════

/*
SELECT COUNT(*) AS RemainingFutureTimestamps
FROM DeviceData
WHERE UpdateTime > DATEADD(MINUTE, 5, ServerTime);
*/
