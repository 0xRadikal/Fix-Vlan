$ErrorActionPreference='SilentlyContinue'
$ts="C:\Program Files\Wireshark\tshark.exe"
$srcmac='<REDACTED_MAC>'
$pm="C:\Windows\Temp\ms_20.pcapng"
Write-Output "===== ALL FRAMES in ms_20 ====="
& $ts -r $pm -T fields -e frame.number -e eth.src -e eth.dst -e eth.type -e vlan.id -e pppoed.code 2>$null
Write-Output ""
Write-Output "===== inbound PPPoED (not our MAC) detail ====="
& $ts -r $pm -Y "pppoed && eth.src!=$srcmac" -V 2>$null | Select-String -Pattern 'Source:|Destination:|Type:|Code:|Session|VLAN|PPPoE|Tag' | ForEach-Object { $_.Line.Trim() } | Select-Object -First 40
