$ErrorActionPreference='SilentlyContinue'
# Disable all L3 protocol bindings on MonTrunk so RAS/PPPoE won't use it, keep it as pure sniffer
$mon='vEthernet (MonTrunk)'
Write-Output "=== MonTrunk bindings BEFORE ==="
(Get-NetAdapterBinding -Name $mon | Where-Object {$_.Enabled} | Select-Object ComponentID | Format-Table -AutoSize | Out-String).Trim()
# disable IPv4/IPv6/client/server/etc but NOT npcap
foreach($c in @('ms_tcpip6','ms_tcpip','ms_server','ms_msclient','ms_pacer','ms_lltdio','ms_rspndr','ms_lldp','ms_rmcast','ms_implat','ms_ndisuio')){
  Disable-NetAdapterBinding -Name $mon -ComponentID $c -ErrorAction SilentlyContinue
}
Write-Output "=== MonTrunk bindings AFTER ==="
(Get-NetAdapterBinding -Name $mon | Where-Object {$_.Enabled} | Select-Object ComponentID | Format-Table -AutoSize | Out-String).Trim()
# remove any IP it may have
Get-NetIPAddress -InterfaceAlias $mon -ErrorAction SilentlyContinue | Remove-NetIPAddress -Confirm:$false -ErrorAction SilentlyContinue
Write-Output "=== confirm main vNIC still has modem IP ==="
(Get-NetIPAddress -IPAddress 192.168.100.2 | Select-Object InterfaceAlias | Format-List | Out-String).Trim()
