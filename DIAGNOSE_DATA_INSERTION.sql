-- ═══════════════════════════════════════════════════════════════════════════
-- URGENT DIAGNOSTIC - Why is data not inserting?
-- ═══════════════════════════════════════════════════════════════════════════

-- 1. Check VehicleTracking - last update times
SELECT TOP 20
    PK_Vehicle,
    GpsIMEINumber,
    UpdateTime,
    ServerTime,
    DATEDIFF(MINUTE, ServerTime, GETDATE()) AS MinutesSinceLastUpdate,
    EngineStatus,
    Speed
FROM VehicleTracking
ORDER BY ServerTime DESC;

PRINT '══════════════════════════════════════════════════════════════════';
PRINT 'If MinutesSinceLastUpdate > 10 for most devices = DATA NOT INSERTING!';
PRINT '══════════════════════════════════════════════════════════════════';

GO

-- 2. Check DeviceData - recent inserts
SELECT 
    'DeviceData Last 1 Hour' AS TableName,
    COUNT(*) AS RecordCount,
    MAX(ServerTime) AS LatestServerTime,
    DATEDIFF(MINUTE, MAX(ServerTime), GETDATE()) AS MinutesAgo
FROM DeviceData
WHERE ServerTime > DATEADD(HOUR, -1, GETDATE());

GO

-- 3. Check if ANY data inserted in last 10 minutes
SELECT 
    'Last 10 Minutes' AS Period,
    COUNT(*) AS InsertCount
FROM VehicleTracking
WHERE ServerTime > DATEADD(MINUTE, -10, GETDATE());

GO

-- 4. Check specific device
DECLARE @TestIMEI VARCHAR(50) = '869926043350848';  -- Change to your test IMEI

SELECT 
    'Specific Device: ' + @TestIMEI AS Info,
    PK_Vehicle,
    UpdateTime,
    ServerTime,
    DATEDIFF(MINUTE, ServerTime, GETDATE()) AS MinutesAgo,
    Latitude,
    Longitude,
    Speed,
    EngineStatus
FROM VehicleTracking vt
JOIN VehicleTrackingInformation vti ON vt.PK_Vehicle = vti.PK_Vehicle
WHERE vti.GpsIMEINumber = @TestIMEI;

GO

-- 5. Check for future timestamp rejections in last hour
-- (This would be in AuditLog files, but check if UpdateTime looks suspicious)
SELECT TOP 20
    PK_Vehicle,
    GpsIMEINumber,
    UpdateTime,
    ServerTime,
    DATEDIFF(HOUR, ServerTime, UpdateTime) AS HoursDifference,
    CASE 
        WHEN UpdateTime > DATEADD(MINUTE, 5, ServerTime) THEN '🔴 WOULD BE REJECTED'
        ELSE '✅ OK'
    END AS WouldBeRejected
FROM VehicleTracking
ORDER BY ServerTime DESC;

GO

PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'DIAGNOSIS CHECKLIST:';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '1. If Last 10 Minutes = 0 → NO DATA INSERTING AT ALL';
PRINT '2. If MinutesSinceLastUpdate > 60 → Data stopped hours ago';
PRINT '3. If many "WOULD BE REJECTED" → Future timestamp issue';
PRINT '4. If ServerTime is current but UpdateTime old → Wrong time source';
PRINT '═══════════════════════════════════════════════════════════════════';
