. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'
$ts=(Get-FvTshark)
$srcmac = Get-FvSrcMac
$pm="C:\Windows\Temp\mon.pcapng"
Write-Output "### ALL 16 frames: dir(src/dst), vlan, ethertype, proto ###"
& $ts -r $pm -T fields -e frame.number -e vlan.id -e eth.src -e eth.dst -e eth.type -e _ws.col.Protocol 2>$null
Write-Output "### frames NOT sourced from our MAC $srcmac (i.e. inbound from network) ###"
& $ts -r $pm -Y "eth.src != $srcmac" -T fields -e frame.number -e vlan.id -e eth.src -e _ws.col.Protocol 2>$null
