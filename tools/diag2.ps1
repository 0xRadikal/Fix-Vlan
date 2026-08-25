. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'
$ts=(Get-FvTshark)
$pcap="C:\Windows\Temp\diag1.pcapng"
Write-Output "### All 14 frames: eth.type + src/dst + protocol ###"
& $ts -r $pcap -T fields -e frame.number -e eth.type -e eth.src -e eth.dst -e _ws.col.Protocol -e _ws.col.Info 2>$null
