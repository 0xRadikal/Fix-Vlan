$ErrorActionPreference='SilentlyContinue'
Write-Output "### NIC bindings on Ethernet (filter drivers stacked) ###"
(Get-NetAdapterBinding -Name Ethernet | Where-Object {$_.Enabled} | Select-Object ComponentID,DisplayName | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### ESET / firewall processes ###"
(Get-Process | Where-Object {$_.Name -match 'ekrn|egui|eset'} | Select-Object Name,Id | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### Windows Firewall profiles ###"
(Get-NetFirewallProfile | Select-Object Name,Enabled | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### RAS/PPPoE phonebook entries ###"
(Get-VpnConnection -AllUserConnection | Select-Object Name,ServerAddress | Format-Table -AutoSize | Out-String).Trim()
$pb = "C:\ProgramData\Microsoft\Network\Connections\Pbk\rasphone.pbk"
if (Test-Path $pb) { Write-Output "### rasphone.pbk broadband entries ###"; (Select-String -Path $pb -Pattern '^\[|^DEVICE=|^PhoneNumber=' | ForEach-Object {$_.Line}) -join "`n" }
