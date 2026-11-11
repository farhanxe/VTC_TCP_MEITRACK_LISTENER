-- ============================================================
--  Verification Script for T711L Mileage Fix
--  Run this AFTER deploying the fix to verify mileage is being stored
-- ============================================================

USE [3rdEyE]
GO

PRINT '=================================================='
PRINT 'T711L Mileage Fix Verification'
PRINT 'Date: ' + CONVERT(varchar, GETDATE(), 120)
PRINT '=================================================='
PRINT ''

-- ─────────────────────────────────────────────────────────────
--  1. Get all T711L devices (Port 6063)
-- ─────────────────────────────────────────────────────────────
PRINT '1. T711L Devices (Port 6063):'
PRINT '---------------------------------------------------'
SELECT 
    PK_Vehicle,
    GpsIMEINumber,
    VehicleNumber,
    Port,
    IsActive
FROM VehicleTrackingInformation
WHERE Port = 6063
ORDER BY VehicleNumber
PRINT ''

-- ─────────────────────────────────────────────────────────────
--  2. Recent data with Mileage values (Last 1 hour)
-- ─────────────────────────────────────────────────────────────
PRINT '2. Recent Mileage Data (Last 1 hour):'
PRINT '---------------------------------------------------'
SELECT TOP 50
    v.VehicleNumber,
    d.GpsIMEINumber,
    d.UpdateTime,
    d.ServerTime,
    d.Speed,
    d.Distance,
    d.Mileage,          -- ⭐ Should now have values
    d.EventCode,
    d.EngineStatus,
    d.Latitude,
    d.Longitude
FROM DeviceData d
INNER JOIN VehicleTrackingInformation v 
    ON d.GpsIMEINumber = v.GpsIMEINumber
WHERE v.Port = 6063
    AND d.ServerTime >= DATEADD(HOUR, -1, GETDATE())
ORDER BY d.ServerTime DESC
PRINT ''

-- ─────────────────────────────────────────────────────────────
--  3. Mileage Statistics (Check if NULL values are gone)
-- ─────────────────────────────────────────────────────────────
PRINT '3. Mileage Statistics (Last 24 hours):'
PRINT '---------------------------------------------------'
SELECT 
    v.VehicleNumber,
    v.GpsIMEINumber,
    COUNT(*) AS TotalPackets,
    SUM(CASE WHEN d.Mileage IS NULL THEN 1 ELSE 0 END) AS NullMileageCount,
    SUM(CASE WHEN d.Mileage IS NOT NULL THEN 1 ELSE 0 END) AS ValidMileageCount,
    MIN(d.Mileage) AS MinMileage,
    MAX(d.Mileage) AS MaxMileage,
    AVG(CAST(d.Mileage AS float)) AS AvgMileage,
    MAX(d.ServerTime) AS LastUpdate
FROM DeviceData d
INNER JOIN VehicleTrackingInformation v 
    ON d.GpsIMEINumber = v.GpsIMEINumber
WHERE v.Port = 6063
    AND d.ServerTime >= DATEADD(HOUR, -24, GETDATE())
GROUP BY v.VehicleNumber, v.GpsIMEINumber
ORDER BY ValidMileageCount DESC, v.VehicleNumber
PRINT ''

-- ─────────────────────────────────────────────────────────────
--  4. Mileage Progression (Show odometer increasing over time)
-- ─────────────────────────────────────────────────────────────
PRINT '4. Mileage Progression for First Active Device (Last 50 packets):'
PRINT '---------------------------------------------------'
DECLARE @TestIMEI varchar(50) = 
    (SELECT TOP 1 GpsIMEINumber 
     FROM VehicleTrackingInformation 
     WHERE Port = 6063 AND IsActive = 1)

IF @TestIMEI IS NOT NULL
BEGIN
    SELECT TOP 50
        UpdateTime,
        ServerTime,
        Mileage,
        Mileage - LAG(Mileage) OVER (ORDER BY UpdateTime) AS MileageChange,
        Speed,
        EventCode,
        EngineStatus,
        Latitude,
        Longitude
    FROM DeviceData
    WHERE GpsIMEINumber = @TestIMEI
        AND ServerTime >= DATEADD(HOUR, -24, GETDATE())
    ORDER BY UpdateTime DESC
END
ELSE
BEGIN
    PRINT '  No active T711L devices found'
END
PRINT ''

-- ─────────────────────────────────────────────────────────────
--  5. Distance vs Mileage Check
-- ─────────────────────────────────────────────────────────────
PRINT '5. Distance vs Mileage (Distance should still be 0, Mileage should have values):'
PRINT '---------------------------------------------------'
SELECT TOP 20
    v.VehicleNumber,
    d.UpdateTime,
    d.Distance,         -- Still 0 (trip distance, not implemented yet)
    d.Mileage,          -- Should have value (total odometer)
    d.Speed,
    d.EngineStatus
FROM DeviceData d
INNER JOIN VehicleTrackingInformation v 
    ON d.GpsIMEINumber = v.GpsIMEINumber
WHERE v.Port = 6063
    AND d.ServerTime >= DATEADD(HOUR, -1, GETDATE())
ORDER BY d.ServerTime DESC
PRINT ''

-- ─────────────────────────────────────────────────────────────
--  6. Summary Report
-- ─────────────────────────────────────────────────────────────
PRINT '=================================================='
PRINT 'SUMMARY:'
PRINT '=================================================='

DECLARE @TotalDevices int = (SELECT COUNT(*) FROM VehicleTrackingInformation WHERE Port = 6063)
DECLARE @ActiveDevices int = (SELECT COUNT(*) FROM VehicleTrackingInformation WHERE Port = 6063 AND IsActive = 1)
DECLARE @RecentPackets int = (SELECT COUNT(*) FROM DeviceData d 
    INNER JOIN VehicleTrackingInformation v ON d.GpsIMEINumber = v.GpsIMEINumber
    WHERE v.Port = 6063 AND d.ServerTime >= DATEADD(HOUR, -1, GETDATE()))
DECLARE @PacketsWithMileage int = (SELECT COUNT(*) FROM DeviceData d 
    INNER JOIN VehicleTrackingInformation v ON d.GpsIMEINumber = v.GpsIMEINumber
    WHERE v.Port = 6063 AND d.ServerTime >= DATEADD(HOUR, -1, GETDATE()) AND d.Mileage IS NOT NULL)

PRINT 'Total T711L Devices:          ' + CAST(@TotalDevices AS varchar)
PRINT 'Active Devices:               ' + CAST(@ActiveDevices AS varchar)
PRINT 'Packets (Last Hour):          ' + CAST(@RecentPackets AS varchar)
PRINT 'Packets with Mileage:         ' + CAST(@PacketsWithMileage AS varchar)

IF @RecentPackets > 0
BEGIN
    DECLARE @MileagePercent decimal(5,2) = (@PacketsWithMileage * 100.0) / @RecentPackets
    PRINT 'Mileage Coverage:             ' + CAST(@MileagePercent AS varchar) + '%'
    PRINT ''
    
    IF @MileagePercent >= 90
        PRINT '✅ SUCCESS: Mileage fix is working correctly!'
    ELSE IF @MileagePercent >= 50
        PRINT '⚠️ WARNING: Some packets still missing Mileage. Wait 10 more minutes or check logs.'
    ELSE
        PRINT '❌ ISSUE: Most packets still have NULL Mileage. Check if fix was deployed correctly.'
END
ELSE
    PRINT '⚠️ No recent packets. Wait for devices to send data.'

PRINT '=================================================='
PRINT ''

-- ─────────────────────────────────────────────────────────────
--  Expected Results BEFORE Fix:
--  - Distance = 0 (all packets)
--  - Mileage = NULL (all packets)
--
--  Expected Results AFTER Fix:
--  - Distance = 0 (still, trip distance not implemented)
--  - Mileage = 766, 9381, etc. (actual odometer values)
--  - Mileage Coverage >= 90% (some old packets may still have NULL)
-- ─────────────────────────────────────────────────────────────
