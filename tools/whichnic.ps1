$ErrorActionPreference='SilentlyContinue'
Write-Output "===== MAC of each adapter ====="
Get-NetAdapter -IncludeHidden | Where-Object {$_.MacAddress} | Sort-Object ifIndex | Format-Table -AutoSize ifIndex,Name,MacAddress,Status,InterfaceDescription

Write-Output "===== Which is 00:15:5D:96:E3:00 ? ====="
Get-NetAdapter -IncludeHidden | Where-Object {$_.MacAddress -eq '00-15-5D-96-E3-00'} | Format-List Name,ifIndex,InterfaceDescription,Status

Write-Output "===== Realtek c8:5b:76 vNIC (PPPoE-VLAN827)? ====="
Get-NetAdapter -IncludeHidden | Where-Object {$_.MacAddress -like 'C8-5B-76*'} | Format-List Name,ifIndex,MacAddress,Status

Write-Output "===== PPPoE (rasphone) config ====="
$pb = "$env:APPDATA\Microsoft\Network\Connections\Pbk\rasphone.pbk"
if(Test-Path $pb){ Get-Content $pb | Select-String -Pattern 'Broadband|Device=|DEVICE=|Media=|IpPrioritizeRemote|VpnStrategy' | ForEach-Object {$_.Line} }
$pb2 = "C:\ProgramData\Microsoft\Network\Connections\Pbk\rasphone.pbk"
if(Test-Path $pb2){ Write-Output "--- AllUsers pbk ---"; Get-Content $pb2 | Select-String -Pattern 'Broadband|Device=|DEVICE=|Media=' | ForEach-Object {$_.Line} }

Write-Output "===== vEthernet adapters binding to switches ====="
Get-VMNetworkAdapter -ManagementOS | Format-Table -AutoSize Name,SwitchName,MacAddress
