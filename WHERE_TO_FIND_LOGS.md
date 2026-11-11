# 📁 Where to Find Log Files

## 📍 Log File Location

**Base Path:**
```
<Application Directory>\AuditTrail\<YYYY>\<MM>\<DD>\
```

**Example:**
```
d:\OLD\FARHANX\vts_tcp\FX_TCP\bin\Release\AuditTrail\2026\10\12\
```

## 📂 Log File Structure

### Format:
```
<YYYY>\<MM>\<DD>\<CallerClass>_<Hour>.csv
```

### Example Files:
```
AuditTrail\
  2026\
    10\
      12\
        FX_TCP.WInForm.frm6063_13.csv         (frm6063 logs for 1 PM)
        FX_TCP.WInForm.frm6063_14.csv         (frm6063 logs for 2 PM)
        FX_TCP.Class.DB_Helper_13.csv         (DB_Helper logs for 1 PM)
        IMEI\
          869926043350848\
            FX_TCP.Class.DB_Helper_13.csv     (Per-IMEI logs)
```

## 🔍 Key Log Files for Debugging

### 1. **Rejection Logs** (Future Timestamp)
**File**: `AuditTrail\2026\10\12\FX_TCP.Class.DB_Helper_<Hour>.csv`

**Look for:**
- Method: `6063_FUTURE_REJECTED`
- Message: `⛔ REJECTED FUTURE TIME: DeviceTime=..., ServerTime=..., Drift=...h`

**Example Entry:**
```csv
ID,DateTime,Form,Method,Message
6063_FUTURE_REJECTED,2026-10-12 13:00:05,DB_Helper,PushDeviceData_PORT_6063,"⛔ REJECTED FUTURE TIME: DeviceTime=2026-10-12 13:25:00, ServerTime=2026-10-12 13:00:05, Drift=0.4h"
```

### 2. **Database Errors**
**File**: `AuditTrail\2026\10\12\FX_TCP.Class.DB_Helper_<Hour>.csv`

**Look for:**
- Method: `6063_DB_ERR`
- Message: Database error details

### 3. **Packet Parse Errors**
**File**: `AuditTrail\2026\10\12\FX_TCP.WInForm.frm6063_<Hour>.csv`

**Look for:**
- Method: `6063_PACKET_ERR`
- Message: Packet parsing error details

### 4. **Writer Thread Errors**
**File**: `AuditTrail\2026\10\12\FX_TCP.WInForm.frm6063_<Hour>.csv`

**Look for:**
- Method: `WRITER_LOOP_ERR`
- Message: DB writer thread errors

## 🛠️ How to Check Logs

### PowerShell Commands:

#### 1. Open today's log directory:
```powershell
cd "d:\OLD\FARHANX\vts_tcp\FX_TCP\bin\Release\AuditTrail\$(Get-Date -Format 'yyyy\\MM\\dd')"
```

#### 2. List all log files:
```powershell
Get-ChildItem -Recurse *.csv | Select-Object Name, Length, LastWriteTime
```

#### 3. Check rejection count:
```powershell
Get-Content "FX_TCP.Class.DB_Helper_*.csv" | Select-String "REJECTED"
```

#### 4. Check latest rejections:
```powershell
Get-Content "FX_TCP.Class.DB_Helper_*.csv" | Select-String "REJECTED" | Select-Object -Last 10
```

#### 5. Check DB errors:
```powershell
Get-Content "*_*.csv" | Select-String "6063_DB_ERR"
```

#### 6. Open current hour log:
```powershell
notepad "FX_TCP.Class.DB_Helper_$(Get-Date -Format 'HH').csv"
```

## 📊 Log Analysis

### Count Rejections:
```powershell
(Get-Content "*DB_Helper*.csv" | Select-String "REJECTED").Count
```

### Find IMEIs being rejected:
```powershell
Get-Content "*DB_Helper*.csv" | Select-String "REJECTED" | ForEach-Object { 
    if ($_ -match "IMEI:(\d+)") { $matches[1] }
} | Sort-Object -Unique
```

### Check time drift distribution:
```powershell
Get-Content "*DB_Helper*.csv" | Select-String "Drift=" | ForEach-Object {
    if ($_ -match "Drift=([\d\.]+)h") { [float]$matches[1] }
} | Measure-Object -Average -Maximum -Minimum
```

## ⚙️ Enable/Disable Logging

**File**: `App.config`

**Setting**:
```xml
<appSettings>
  <add key="KEEP_AUDIT_LOG" value="1"/>  <!-- 1 = ON, 0 = OFF -->
</appSettings>
```

**Note**: AuditLog checks this setting before writing!

## 🚨 Current Logging (After Our Changes)

### What IS logged (to file):
- ✅ DB errors → `6063_DB_ERR`
- ✅ Packet errors → `6063_PACKET_ERR`
- ✅ Future timestamp rejections → `6063_FUTURE_REJECTED`
- ✅ Writer thread errors → `WRITER_LOOP_ERR`

### What is NOT logged:
- ❌ Per-packet success (removed for performance)
- ❌ Deduplication events (removed for performance)
- ❌ Connection/disconnection (removed for performance)

## 📝 Quick Diagnostic Script

Save as `check_logs.ps1`:

```powershell
$today = Get-Date -Format 'yyyy\\MM\\dd'
$logPath = "d:\OLD\FARHANX\vts_tcp\FX_TCP\bin\Release\AuditTrail\$today"

Write-Host "Checking logs in: $logPath" -ForegroundColor Green

if (Test-Path $logPath) {
    cd $logPath
    
    Write-Host "`n🔴 REJECTIONS:" -ForegroundColor Red
    $rejections = (Get-Content "*DB_Helper*.csv" -ErrorAction SilentlyContinue | Select-String "REJECTED")
    Write-Host "   Count: $($rejections.Count)"
    if ($rejections.Count -gt 0) {
        Write-Host "   Latest 5:" -ForegroundColor Yellow
        $rejections | Select-Object -Last 5 | ForEach-Object { Write-Host "   $_" }
    }
    
    Write-Host "`n🔵 DB ERRORS:" -ForegroundColor Blue
    $dbErrors = (Get-Content "*_*.csv" -ErrorAction SilentlyContinue | Select-String "6063_DB_ERR")
    Write-Host "   Count: $($dbErrors.Count)"
    
    Write-Host "`n🟢 PACKET ERRORS:" -ForegroundColor Green
    $packetErrors = (Get-Content "*frm6063*.csv" -ErrorAction SilentlyContinue | Select-String "6063_PACKET_ERR")
    Write-Host "   Count: $($packetErrors.Count)"
    
} else {
    Write-Host "Log directory not found!" -ForegroundColor Red
}
```

Run: `.\check_logs.ps1`

---

*Log Location: Application Directory + \AuditTrail\YYYY\MM\DD\*
*File Format: CSV with headers*
*Updated hourly (one file per hour)*
