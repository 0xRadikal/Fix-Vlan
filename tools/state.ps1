$ErrorActionPreference='SilentlyContinue'
(Get-VMNetworkAdapterVlan -ManagementOS | Select VMNetworkAdapterName,OperationMode,AccessVlanId | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### 192.168.100.2 iface ###"
(Get-NetIPAddress -IPAddress 192.168.100.2 | Select InterfaceAlias | Format-List | Out-String).Trim()
Write-Output "### modem quick ping ###"
$p=Test-Connection 192.168.100.1 -Count 2 2>$null; "replies=$(($p|Measure-Object).Count)"
