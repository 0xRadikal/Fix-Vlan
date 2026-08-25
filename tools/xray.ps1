$ErrorActionPreference='SilentlyContinue'
$xi = (Get-NetAdapter -Name 'xray_tun').ifIndex
Write-Output "xray_tun ifIndex=$xi"
Write-Output "### ALL routes on xray_tun ###"
(Get-NetRoute -InterfaceIndex $xi | Select-Object DestinationPrefix,NextHop,RouteMetric | Sort-Object DestinationPrefix | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### interface metrics ###"
(Get-NetIPInterface -AddressFamily IPv4 | Where-Object {$_.InterfaceAlias -match 'xray|vEthernet .PPPoE|Wi-Fi'} | Select-Object InterfaceAlias,InterfaceMetric,Forwarding | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### route print 192.168.100.* ###"
(& route print 192.168.100.* | Out-String).Trim()
