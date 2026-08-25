. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
(Get-VMNetworkAdapterVlan -ManagementOS | Select-Object VMNetworkAdapterName,OperationMode,AccessVlanId | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### 192.168.100.2 iface ###"
(Get-NetIPAddress -IPAddress 192.168.100.2 | Select-Object InterfaceAlias | Format-List | Out-String).Trim()
Write-Output "### modem quick ping ###"
$p=Test-Connection $modemIp -Count 2 2>$null; "replies=$(($p|Measure-Object).Count)"
