. C:\Windows\Temp\hwlib.ps1
$ErrorActionPreference='SilentlyContinue'
# Intentionally non-fatal: if login fails the pages below simply return empty
# and the script reports nothing found, which is the desired diagnostic output.
try { HW-Connect | Out-Null } catch { Write-Debug "HW-Connect failed: $($_.Exception.Message)" }
Start-Sleep -Milliseconds 500

Write-Output "===== DEVICE INFO (SN / model / versions) ====="
$di = HW-Get "/html/ssmp/deviceinfo/deviceinfo.asp"
if(-not $di){ $di = HW-Get "/html/ssmp/deviceinfo/deviceinfocut.asp" }
# extract interesting JS var assignments and SN-like tokens
($di -split "`n") | Where-Object { $_ -match 'SN|Serial|erial|Model|Version|Vendor|MAC|EquipmentId|DeviceType|ProductClass' } | ForEach-Object { $_.Trim() } | Select-Object -First 40

Write-Output ""
Write-Output "===== OPTIC INFO ====="
$oi = HW-Get "/html/amp/opticinfo/opticinfo.asp"
($oi -split "`n") | Where-Object { $_ -match 'OpticInfo|stOptic|State|LinkTime|TxPower|RxPower|Temperature|Voltage|Bias' } | ForEach-Object { $_.Trim() } | Select-Object -First 30
