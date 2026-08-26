param([string]$Pcap="C:\Windows\Temp\scan_801_1600.pcapng")
. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'
$ts=(Get-FvTshark)
$srcmac = Get-FvSrcMac
Write-Output "==================== DEEP FRAME PROBE ===================="

Write-Output "1) count eth.src==our MAC (ANY):"
(& $ts -r $Pcap -Y "eth.src==$srcmac" 2>$null | Measure-Object).Count

Write-Output "2) count eth.src==our && eth.type==0x8100 (tagged):"
(& $ts -r $Pcap -Y "eth.src==$srcmac && eth.type==0x8100" 2>$null | Measure-Object).Count

Write-Output "3) count eth.src==our && vlan (has 802.1Q):"
(& $ts -r $Pcap -Y "eth.src==$srcmac && vlan" 2>$null | Measure-Object).Count

Write-Output "4) count eth.src==our && pppoed (dissected as PPPoE-Discovery):"
(& $ts -r $Pcap -Y "eth.src==$srcmac && pppoed" 2>$null | Measure-Object).Count

Write-Output "5) count frames with vlan.etype==0x8863 (inner ethertype PPPoE-disc under vlan):"
(& $ts -r $Pcap -Y "vlan.etype==0x8863" 2>$null | Measure-Object).Count

Write-Output "6) FULL -x hex dump of first frame from our MAC:"
$fn=(& $ts -r $Pcap -Y "eth.src==$srcmac" -T fields -e frame.number 2>$null | Select-Object -First 1)
Write-Output ("   first our-MAC frame number = " + $fn)
if($fn){ & $ts -r $Pcap -Y "frame.number==$fn" -x 2>$null }

Write-Output "7) FULL -V protocol tree of that same frame:"
if($fn){ & $ts -r $Pcap -Y "frame.number==$fn" -V 2>$null | Select-Object -First 60 }

Write-Output "==================== END DEEP PROBE ===================="
