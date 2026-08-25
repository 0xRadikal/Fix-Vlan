. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
$ifidx = (Get-NetAdapter -Name 'vEthernet (PPPoE-VLAN827)').ifIndex
Write-Output "vEthernet-827 ifIndex = $ifidx"
# add a direct on-link route for the modem subnet via vEthernet-827 with low metric
Remove-NetRoute -DestinationPrefix '192.168.100.0/24' -Confirm:$false -ErrorAction SilentlyContinue
New-NetRoute -DestinationPrefix '192.168.100.0/24' -InterfaceIndex $ifidx -NextHop '0.0.0.0' -RouteMetric 1 -ErrorAction SilentlyContinue | Out-Null
Write-Output "### routes for 192.168.100.0/24 now ###"
(Get-NetRoute -DestinationPrefix '192.168.100.0/24' | Select-Object InterfaceAlias,NextHop,RouteMetric | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### re-test route decision to modem ###"
(Find-NetRoute -RemoteIPAddress $modemIp | Select-Object IPAddress,InterfaceAlias | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### ping modem now ###"
$p = Test-Connection $modemIp -Count 3 2>$null
Write-Output "replies: $(($p|Measure-Object).Count)/3"
