-- ============================================================
--  ADD NOVEMBER 2026 PARTITIONS TO T711L STORED PROCEDURES
--  Run this BEFORE deploying the buffered packet fix
-- ============================================================

USE [3rdEyE]
GO

-- ============================================================
--  UPDATE: T711L_Insert_Insert
-- ============================================================
IF OBJECT_ID('dbo.T711L_Insert_Insert', 'P') IS NOT NULL
    DROP PROCEDURE dbo.T711L_Insert_Insert
GO

CREATE PROCEDURE [dbo].[T711L_Insert_Insert]
(
    @GpsIMEINumber          varchar(50),
    @UpdateTime             datetime,
    @Latitude               decimal(18,6),
    @Longitude              decimal(18,6),
    @Altitude               decimal(18,2)   = 0,
    @EngineStatus           varchar(5)      = '0',
    @Course                 decimal(18,2)   = 0,
    @Temperature            decimal(18,2)   = 0,
    @Fuel                   decimal(18,2)   = 0,
    @Speed                  decimal(18,2)   = 0,
    @Distance               decimal(18,5)   = 0,
    @Mileage                decimal(18,0)   = NULL,
    @EventCode              varchar(5)      = '0',
    @Status_PostionValidity varchar(1)      = 'V',
    @Status_SateliteCount   int             = 0,
    @Status_GSMSignalStrength int           = 0,
    @RemainingCash          int             = 0
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @PK_Vehicle uniqueidentifier =
        (SELECT TOP 1 PK_Vehicle
         FROM   VehicleTrackingInformation
         WHERE  GpsIMEINumber = @GpsIMEINumber);

    IF @PK_Vehicle IS NULL
    BEGIN
        SELECT 'T711L-InsertInsert-No vehicle found for IMEI: ' + @GpsIMEINumber AS RESPONSE;
        RETURN;
    END

    DECLARE @Now datetime = GETDATE();

    -- Update live-tracking row (single row per vehicle)
    UPDATE VehicleTracking SET
        WillInsert                  = 1,
        Latitude                    = @Latitude,
        Longitude                   = @Longitude,
        Altitude                    = @Altitude,
        EngineStatus                = @EngineStatus,
        Course                      = @Course,
        Temperature                 = @Temperature,
        Fuel                        = @Fuel,
        Speed                       = @Speed,
        Distance                    = @Distance,
        Mileage                     = ISNULL(@Mileage, Mileage),
        EventCode                   = @EventCode,
        Status_PostionValidity      = @Status_PostionValidity,
        Status_SateliteCount        = @Status_SateliteCount,
        Status_GSMSignalStrength    = @Status_GSMSignalStrength,
        RemainingCash               = @RemainingCash,
        UpdateTime                  = @UpdateTime,
        ServerTime                  = @Now
    WHERE PK_Vehicle = @PK_Vehicle;

    -- ⭐ ADDED: November 2026 partitions
    IF      (@UpdateTime >= '2026-11-21')
        INSERT INTO [3rdEyE_TrackingDataBase_2026_11_x3].dbo.DeviceData
            (FK_Vehicle,GpsIMEINumber,Latitude,Longitude,Altitude,EngineStatus,Course,
             Temperature,Fuel,Speed,Distance,EventCode,RemainingCash,
             Status_PostionValidity,Status_SateliteCount,Status_GSMSignalStrength,
             Mileage,UpdateTime,ServerTime)
        VALUES
            (@PK_Vehicle,@GpsIMEINumber,@Latitude,@Longitude,@Altitude,@EngineStatus,@Course,
             @Temperature,@Fuel,@Speed,@Distance,@EventCode,@RemainingCash,
             @Status_PostionValidity,@Status_SateliteCount,@Status_GSMSignalStrength,
             @Mileage,@UpdateTime,@Now);

    ELSE IF (@UpdateTime >= '2026-11-11' AND @UpdateTime < '2026-11-21')
        INSERT INTO [3rdEyE_TrackingDataBase_2026_11_x2].dbo.DeviceData
            (FK_Vehicle,GpsIMEINumber,Latitude,Longitude,Altitude,EngineStatus,Course,
             Temperature,Fuel,Speed,Distance,EventCode,RemainingCash,
             Status_PostionValidity,Status_SateliteCount,Status_GSMSignalStrength,
             Mileage,UpdateTime,ServerTime)
        VALUES
            (@PK_Vehicle,@GpsIMEINumber,@Latitude,@Longitude,@Altitude,@EngineStatus,@Course,
             @Temperature,@Fuel,@Speed,@Distance,@EventCode,@RemainingCash,
             @Status_PostionValidity,@Status_SateliteCount,@Status_GSMSignalStrength,
             @Mileage,@UpdateTime,@Now);

    ELSE IF (@UpdateTime >= '2026-11-01' AND @UpdateTime < '2026-11-11')
        INSERT INTO [3rdEyE_TrackingDataBase_2026_11_x1].dbo.DeviceData
            (FK_Vehicle,GpsIMEINumber,Latitude,Longitude,Altitude,EngineStatus,Course,
             Temperature,Fuel,Speed,Distance,EventCode,RemainingCash,
             Status_PostionValidity,Status_SateliteCount,Status_GSMSignalStrength,
             Mileage,UpdateTime,ServerTime)
        VALUES
            (@PK_Vehicle,@GpsIMEINumber,@Latitude,@Longitude,@Altitude,@EngineStatus,@Course,
             @Temperature,@Fuel,@Speed,@Distance,@EventCode,@RemainingCash,
             @Status_PostionValidity,@Status_SateliteCount,@Status_GSMSignalStrength,
             @Mileage,@UpdateTime,@Now);

    -- Existing June partitions...
    ELSE IF (@UpdateTime >= '2026-06-21')
        INSERT INTO [3rdEyE_TrackingDataBase_2026_06_x3].dbo.DeviceData
            (FK_Vehicle,GpsIMEINumber,Latitude,Longitude,Altitude,EngineStatus,Course,
             Temperature,Fuel,Speed,Distance,EventCode,RemainingCash,
             Status_PostionValidity,Status_SateliteCount,Status_GSMSignalStrength,
             Mileage,UpdateTime,ServerTime)
        VALUES
            (@PK_Vehicle,@GpsIMEINumber,@Latitude,@Longitude,@Altitude,@EngineStatus,@Course,
             @Temperature,@Fuel,@Speed,@Distance,@EventCode,@RemainingCash,
             @Status_PostionValidity,@Status_SateliteCount,@Status_GSMSignalStrength,
             @Mileage,@UpdateTime,@Now);

    ELSE
    BEGIN
        SELECT 'T711L-InsertInsert-OK-UpdateTime out of range: ' + CONVERT(varchar, @UpdateTime, 120) AS RESPONSE;
        RETURN;
    END

    SELECT 'T711L-InsertInsert-OK' AS RESPONSE;
END
GO


-- ============================================================
--  UPDATE: T711L__Insert (CRITICAL FOR BUFFERED PACKETS!)
-- ============================================================
IF OBJECT_ID('dbo.T711L__Insert', 'P') IS NOT NULL
    DROP PROCEDURE dbo.T711L__Insert
GO

CREATE PROCEDURE [dbo].[T711L__Insert]
(
    @PK_Vehicle             uniqueidentifier,
    @GpsIMEINumber          varchar(50),
    @UpdateTime             datetime,
    @Latitude               decimal(18,6),
    @Longitude              decimal(18,6),
    @Altitude               decimal(18,2)   = 0,
    @EngineStatus           varchar(5)      = '0',
    @Course                 decimal(18,2)   = 0,
    @Temperature            decimal(18,2)   = 0,
    @Fuel                   decimal(18,2)   = 0,
    @Speed                  decimal(18,2)   = 0,
    @Distance               decimal(18,5)   = 0,
    @Mileage                decimal(18,0)   = NULL,
    @EventCode              varchar(5)      = '0',
    @Status_PostionValidity varchar(1)      = 'V',
    @Status_SateliteCount   int             = 0,
    @Status_GSMSignalStrength int           = 0,
    @RemainingCash          int             = 0
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Now datetime = GETDATE();

    -- ⭐ ADDED: November 2026 partitions (CRITICAL FOR BUFFERED PACKETS!)
    IF      (@UpdateTime >= '2026-11-21')
        INSERT INTO [3rdEyE_TrackingDataBase_2026_11_x3].dbo.DeviceData
            (FK_Vehicle,GpsIMEINumber,Latitude,Longitude,Altitude,EngineStatus,Course,
             Temperature,Fuel,Speed,Distance,EventCode,RemainingCash,
             Status_PostionValidity,Status_SateliteCount,Status_GSMSignalStrength,
             Mileage,UpdateTime,ServerTime)
        VALUES
            (@PK_Vehicle,@GpsIMEINumber,@Latitude,@Longitude,@Altitude,@EngineStatus,@Course,
             @Temperature,@Fuel,@Speed,@Distance,@EventCode,@RemainingCash,
             @Status_PostionValidity,@Status_SateliteCount,@Status_GSMSignalStrength,
             @Mileage,@UpdateTime,@Now);

    ELSE IF (@UpdateTime >= '2026-11-11' AND @UpdateTime < '2026-11-21')
        INSERT INTO [3rdEyE_TrackingDataBase_2026_11_x2].dbo.DeviceData
            (FK_Vehicle,GpsIMEINumber,Latitude,Longitude,Altitude,EngineStatus,Course,
             Temperature,Fuel,Speed,Distance,EventCode,RemainingCash,
             Status_PostionValidity,Status_SateliteCount,Status_GSMSignalStrength,
             Mileage,UpdateTime,ServerTime)
        VALUES
            (@PK_Vehicle,@GpsIMEINumber,@Latitude,@Longitude,@Altitude,@EngineStatus,@Course,
             @Temperature,@Fuel,@Speed,@Distance,@EventCode,@RemainingCash,
             @Status_PostionValidity,@Status_SateliteCount,@Status_GSMSignalStrength,
             @Mileage,@UpdateTime,@Now);

    ELSE IF (@UpdateTime >= '2026-11-01' AND @UpdateTime < '2026-11-11')
        INSERT INTO [3rdEyE_TrackingDataBase_2026_11_x1].dbo.DeviceData
            (FK_Vehicle,GpsIMEINumber,Latitude,Longitude,Altitude,EngineStatus,Course,
             Temperature,Fuel,Speed,Distance,EventCode,RemainingCash,
             Status_PostionValidity,Status_SateliteCount,Status_GSMSignalStrength,
             Mileage,UpdateTime,ServerTime)
        VALUES
            (@PK_Vehicle,@GpsIMEINumber,@Latitude,@Longitude,@Altitude,@EngineStatus,@Course,
             @Temperature,@Fuel,@Speed,@Distance,@EventCode,@RemainingCash,
             @Status_PostionValidity,@Status_SateliteCount,@Status_GSMSignalStrength,
             @Mileage,@UpdateTime,@Now);

    -- Existing June partitions...
    ELSE IF (@UpdateTime >= '2026-06-21')
        INSERT INTO [3rdEyE_TrackingDataBase_2026_06_x3].dbo.DeviceData
            (FK_Vehicle,GpsIMEINumber,Latitude,Longitude,Altitude,EngineStatus,Course,
             Temperature,Fuel,Speed,Distance,EventCode,RemainingCash,
             Status_PostionValidity,Status_SateliteCount,Status_GSMSignalStrength,
             Mileage,UpdateTime,ServerTime)
        VALUES
            (@PK_Vehicle,@GpsIMEINumber,@Latitude,@Longitude,@Altitude,@EngineStatus,@Course,
             @Temperature,@Fuel,@Speed,@Distance,@EventCode,@RemainingCash,
             @Status_PostionValidity,@Status_SateliteCount,@Status_GSMSignalStrength,
             @Mileage,@UpdateTime,@Now);

    ELSE
    BEGIN
        SELECT 'T711L-_Insert-OK-UpdateTime out of range: ' + CONVERT(varchar, @UpdateTime, 120) AS RESPONSE;
        RETURN;
    END

    SELECT 'T711L-_Insert-OK' AS RESPONSE;
END
GO

PRINT '✅ November 2026 partitions added to T711L stored procedures!'
PRINT '⚠️ Make sure these databases exist:'
PRINT '   - [3rdEyE_TrackingDataBase_2026_11_x1]'
PRINT '   - [3rdEyE_TrackingDataBase_2026_11_x2]'
PRINT '   - [3rdEyE_TrackingDataBase_2026_11_x3]'
PRINT ''
PRINT 'Run this to check:'
PRINT 'SELECT name FROM sys.databases WHERE name LIKE ''%2026_11%'''
