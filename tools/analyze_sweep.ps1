$ErrorActionPreference='SilentlyContinue'
$ts="C:\Program Files\Wireshark\tshark.exe"
foreach($f in @('VLAN-827','VLAN-311','VLAN-312','UNTAGGED')){
  $pm="C:\Windows\Temp\sweep_$f.pcapng"
  if(-not (Test-Path $pm)){ continue }
  Write-Output "############ $f ############"
  Write-Output "--- ALL PPPoED frames (raw): num, ethtype, vlan, src->dst ---"
  & $ts -r $pm -T fields -e frame.number -e eth.type -e vlan.id -e eth.src -e eth.dst -e _ws.col.Protocol 2>$null | Where-Object {$_ -match '8863|8864|PPPo'}
  Write-Output "--- frames from OUR mac <REDACTED_MAC> ---"
  & $ts -r $pm -T fields -e frame.number -e eth.type -e vlan.id -e _ws.col.Protocol -Y "eth.src==<REDACTED_MAC>" 2>$null
}
