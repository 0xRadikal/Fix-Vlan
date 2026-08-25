. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
Write-Output "### VLAN config on vNIC ###"
(Get-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' | Select-Object OperationMode,AccessVlanId | Format-List | Out-String).Trim()
Write-Output "### clear ARP, then ping modem ###"
arp -d * 2>$null | Out-Null
$ping = Test-Connection $modemIp -Count 4 2>$null
Write-Output "ping replies: $(($ping | Measure-Object).Count) / 4"
Write-Output "### ARP entry for $modemIp (did modem answer at L2?) ###"
arp -a $modemIp 2>$null
Write-Output "### which interface holds 192.168.100.2 ###"
(Get-NetIPAddress -IPAddress 192.168.100.2 | Select-Object InterfaceAlias,IPAddress | Format-List | Out-String).Trim()
