. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
Write-Output "===== VMSWITCH ====="
Get-VMSwitch | Select-Object Name,SwitchType,NetAdapterInterfaceDescription,AllowManagementOS | Format-List

Write-Output "===== VMNET ADAPTER VLAN (ManagementOS) ====="
Get-VMNetworkAdapterVlan -ManagementOS | Select-Object ParentAdapter,OperationMode,AccessVlanId,NativeVlanId | Format-List

Write-Output "===== NET ADAPTERS ====="
Get-NetAdapter | Sort-Object ifIndex | Format-Table -AutoSize ifIndex,Name,InterfaceDescription,Status,MacAddress,LinkSpeed

Write-Output "===== IP CONFIG (v4) ====="
Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -notlike '169.254*'} | Sort-Object ifIndex | Format-Table -AutoSize ifIndex,InterfaceAlias,IPAddress,PrefixLength

Write-Output "===== ROUTES (default + modem subnet) ====="
Get-NetRoute -AddressFamily IPv4 | Where-Object {$_.DestinationPrefix -eq '0.0.0.0/0' -or $_.DestinationPrefix -like '192.168.100.*'} | Sort-Object RouteMetric | Format-Table -AutoSize ifIndex,DestinationPrefix,NextHop,RouteMetric

Write-Output "===== MODEM REACHABILITY ====="
$p = Test-Connection -ComputerName $modemIp -Count 2 -Quiet
Write-Output ("ping $modemIp = " + $p)

Write-Output "===== RAS PPPoE CONNECTION ====="
Get-VpnConnection -AllUserConnection | Select-Object Name,ConnectionStatus | Format-List
$rd = (rasdial) 2>&1
Write-Output ("rasdial status: " + ($rd -join ' | '))

Write-Output "===== ESET FILTER BINDING (Ethernet) ====="
Get-NetAdapterBinding -Name 'Ethernet' | Where-Object {$_.ComponentID -like '*Epfw*' -or $_.DisplayName -like '*ESET*'} | Format-Table -AutoSize Name,ComponentID,DisplayName,Enabled
