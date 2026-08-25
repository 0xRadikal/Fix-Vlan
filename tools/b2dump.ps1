$ErrorActionPreference='SilentlyContinue'
$ts="C:\Program Files\Wireshark\tshark.exe"
$pm="C:\Windows\Temp\bmon2.pcapng"
Write-Output "=== all 22 frames: type/proto/src/dst/vlan ==="
& $ts -r $pm -T fields -e frame.number -e eth.type -e vlan.id -e eth.src -e eth.dst -e _ws.col.Protocol 2>$null
