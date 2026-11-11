# T711L Mileage/Distance Storage Fix

## Issue Summary
T711L devices were sending mileage data in their GPS packets, but the server was:
- **Not parsing** the mileage field (Field 14) from packets
- **Hardcoding Distance to "0"** in frm6063.cs  
- **Sending Mileage as DBNull** to the database

Result: All T711L device records showed 0 for Distance and NULL for Mileage.

---

## T711L Packet Format Reference

Based on analysis document `T711L_PACKET_ANALYSIS.txt`:

```
Sample Packet:
$$A155,861490079986445,AAA,35,23.963763,90.620880,261001073324,A,10,23,1,65,0.9,4,766,9381,...

Field Breakdown:
Index | Value       | Description
------|-------------|----------------------------------
0     | $$A155      | Device ID header
1     | 861490...   | IMEI
2     | AAA         | Command
3     | 35          | Event code
4     | 23.963763   | Latitude
5     | 90.620880   | Longitude
6     | 261001...   | DateTime (DDMMYYHHMMSS)
7     | A           | GPS validity
8     | 10          | Satellites
9     | 23          | GSM signal strength
10    | 1           | Speed (km/h)
11    | 65          | Course (degrees)
12    | 0.9         | HDOP
13    | 4           | Altitude (meters)
14    | 766         | ⭐ MILEAGE (Odometer in km)
15    | 9381        | Runtime
16    | 470|1|...   | Cell tower info
17    | 0000        | IO Port status
18    | 0000|...    | Analog values
19    | 00000001    | Status flags
```

**Field 14 contains the vehicle's total odometer/mileage reading in kilometers.**

---

## Changes Made

### 1. **DB_Helper.cs** - Added Mileage Property

**File:** `FX_TCP\Class\DB_Helper.cs`

#### Change 1: Added Mileage property to DB_Helper_Data class
```csharp
public class DB_Helper_Data
{
    // ... existing properties ...
    public string EventCode { get; set; }
    public long? Mileage { get; set; }  // Odometer reading in km (Field 14 in T711L)
}
```

#### Change 2: Updated T711L_InsertParams to send actual Mileage value
```csharp
// OLD:
new System.Data.SqlClient.SqlParameter("@Mileage", DBNull.Value) { IsNullable = true },

// NEW:
new System.Data.SqlClient.SqlParameter("@Mileage", d.Mileage.HasValue ? (object)d.Mileage.Value : DBNull.Value) { IsNullable = true },
```

#### Change 3: Updated T711L_UpdateParams (same fix)
```csharp
new System.Data.SqlClient.SqlParameter("@Mileage", d.Mileage.HasValue ? (object)d.Mileage.Value : DBNull.Value) { IsNullable = true },
```

#### Change 4: Updated T711L_HeartbeatParams (same fix)
```csharp
new System.Data.SqlClient.SqlParameter("@Mileage", d.Mileage.HasValue ? (object)d.Mileage.Value : DBNull.Value) { IsNullable = true },
```

---

### 2. **frm6063.cs** - Parse Field 14 as Mileage

**File:** `FX_TCP\WInForm\frm6063.cs`

**Location:** In the `ProcessPacket` method, after parsing Altitude (Field 13)

```csharp
d.Altitude = ParseDouble(SafeField(f, 13, "0"));

// ── Parse Mileage (Field 14: Odometer in km) ──
string mileageStr = SafeField(f, 14, null);
if (!string.IsNullOrEmpty(mileageStr) && long.TryParse(mileageStr, out long mileageValue))
{
    d.Mileage = mileageValue;
}
else
{
    d.Mileage = null;  // NULL if not present or invalid
}

d.EngineStatus = DeriveEngineStatus(d.EventCode, SafeField(f, 17, "0000"));
```

**Logic:**
- Safely extracts Field 14 from the packet
- Validates it's a valid integer
- Stores in `d.Mileage` property
- If invalid or missing, stores NULL (database handles NULL gracefully)

---

## Database Schema (Already Correct)

The stored procedures already had the correct schema:

**T711L_Insert_Insert:**
```sql
@Mileage decimal(18,0) = NULL
```

**UPDATE statements:**
```sql
Mileage = ISNULL(@Mileage, Mileage)
```

This means:
- If `@Mileage` has a value, update it
- If `@Mileage` is NULL, keep the existing Mileage value (don't overwrite)

**INSERT statements:**
```sql
INSERT INTO DeviceData (..., Mileage, ...)
VALUES (..., @Mileage, ...)
```

---

## Testing & Verification

### Before Fix:
```sql
SELECT TOP 10 
    GpsIMEINumber, 
    UpdateTime, 
    Distance,    -- Always 0
    Mileage,     -- Always NULL
    Speed,
    Latitude,
    Longitude
FROM DeviceData
WHERE GpsIMEINumber IN (SELECT GpsIMEINumber FROM VehicleTrackingInformation WHERE Port = 6063)
ORDER BY UpdateTime DESC
```

**Expected Result:** Distance = 0, Mileage = NULL

---

### After Fix:
Run the same query after deploying the fix and waiting for new packets:

**Expected Result:** 
- Distance = 0 (still, as we're not calculating trip distance yet)
- Mileage = **766, 9381, etc.** (actual odometer values from devices)

---

## Deployment Steps

1. **Stop the FX_TCP service** (Port 6063 listener)
   ```cmd
   net stop FX_TCP_Service
   ```

2. **Backup current executable**
   ```cmd
   copy "FX_TCP\bin\Release\FX_TCP.exe" "FX_TCP\bin\Release\FX_TCP.exe.backup"
   ```

3. **Build Release version**
   ```cmd
   "C:\Program Files\Microsoft Visual Studio\2022\Community\MSBuild\Current\Bin\MSBuild.exe" ^
       "FX_TCP\FX_TCP.csproj" /t:Rebuild /p:Configuration=Release
   ```

4. **Deploy new executable**
   ```cmd
   copy "FX_TCP\bin\Release\FX_TCP.exe" "C:\Production\FX_TCP\FX_TCP.exe"
   ```

5. **Start the service**
   ```cmd
   net start FX_TCP_Service
   ```

6. **Monitor logs**
   - Check `AuditLog` table for any parsing errors
   - Verify packets are being received
   - Run verification query after 5-10 minutes

---

## Rollback Plan

If issues occur:

1. **Stop service**
   ```cmd
   net stop FX_TCP_Service
   ```

2. **Restore backup**
   ```cmd
   copy "FX_TCP\bin\Release\FX_TCP.exe.backup" "C:\Production\FX_TCP\FX_TCP.exe"
   ```

3. **Start service**
   ```cmd
   net start FX_TCP_Service
   ```

---

## Additional Notes

### Why Distance is still "0"
The `Distance` field is typically used for **trip distance** (distance since last stop or reset), not total odometer.

To implement trip distance calculation, you would need to:
1. Track the previous Mileage value per device
2. Calculate: `Distance = Current_Mileage - Previous_Mileage`
3. Reset when vehicle stops (EventCode = 9, EngineStatus = 0)

**This is a separate feature** and was not part of this fix.

---

## Related Files

- **Packet Analysis:** `T711L_PACKET_ANALYSIS.txt`
- **Stored Procedures:** `FX_TCP\SQL\T711L_StoredProcedures.sql`
- **Code Changes:**
  - `FX_TCP\Class\DB_Helper.cs`
  - `FX_TCP\WInForm\frm6063.cs`

---

## Status: ✅ FIXED & COMPILED

**Date:** 2026-10-11  
**Build:** Release configuration compiled successfully  
**Ready for Deployment:** Yes

---

## Summary

✅ **DB_Helper_Data** now has `Mileage` property  
✅ **frm6063.cs** now parses Field 14 as Mileage  
✅ **DB_Helper.cs** now sends actual Mileage to database  
✅ **Compiled successfully** with no errors  
✅ **Database schema** already supports Mileage (no DB changes needed)

**Next Step:** Deploy to production and verify Mileage values are being stored correctly.
