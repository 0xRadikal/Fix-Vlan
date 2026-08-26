. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'

# Both MACs below are resolved at run time (FV_MONTRUNK_MAC / FV_SRC_MAC or live
# adapter discovery) — they used to be hard-coded to this machine's real
# addresses, which both leaked them and made the script useless elsewhere.
$monMac = Get-FvMonTrunkMac                  # $null when FV_MONTRUNK_MAC is unset
Write-Output "===== MAC of each adapter ====="
Get-NetAdapter -IncludeHidden | Where-Object {$_.MacAddress} | Sort-Object ifIndex | Format-Table -AutoSize ifIndex,Name,MacAddress,Status,InterfaceDescription

Write-Output "===== Which adapter owns the MonTrunk MAC? ====="
if($monMac){
  $monWin = Convert-FvMacToWindows $monMac
  Get-NetAdapter -IncludeHidden | Where-Object {$_.MacAddress -eq $monWin} | Format-List Name,ifIndex,InterfaceDescription,Status
} else {
  Write-Output "(skipped: set FV_MONTRUNK_MAC to identify the monitor vNIC)"
}

$oui = Get-FvSrcOuiWindows
Write-Output "===== vNIC sharing our NIC vendor prefix $oui (PPPoE-VLAN827)? ====="
Get-NetAdapter -IncludeHidden | Where-Object {$_.MacAddress -like "$oui*"} | Format-List Name,ifIndex,MacAddress,Status

Write-Output "===== PPPoE (rasphone) config ====="
$pb = "$env:APPDATA\Microsoft\Network\Connections\Pbk\rasphone.pbk"
if(Test-Path $pb){ Get-Content $pb | Select-String -Pattern 'Broadband|Device=|DEVICE=|Media=|IpPrioritizeRemote|VpnStrategy' | ForEach-Object {$_.Line} }
$pb2 = "C:\ProgramData\Microsoft\Network\Connections\Pbk\rasphone.pbk"
if(Test-Path $pb2){ Write-Output "--- AllUsers pbk ---"; Get-Content $pb2 | Select-String -Pattern 'Broadband|Device=|DEVICE=|Media=' | ForEach-Object {$_.Line} }

Write-Output "===== vEthernet adapters binding to switches ====="
Get-VMNetworkAdapter -ManagementOS | Format-Table -AutoSize Name,SwitchName,MacAddress
