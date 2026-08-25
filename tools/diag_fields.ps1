. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'
$ts=(Get-FvTshark)
$Pcap="C:\Windows\Temp\poscontrol.pcapng"
Write-Output "==================== FIELD DIAGNOSIS (on positive-control pcap) ===================="

Write-Output "1) tshark version:"
& $ts -v 2>$null | Select-Object -First 1

Write-Output "2) frames matching 'pppoed':"
(& $ts -r $Pcap -Y "pppoed" 2>$null | Measure-Object).Count

Write-Output "3) frames matching 'pppoe':"
(& $ts -r $Pcap -Y "pppoe" 2>$null | Measure-Object).Count

Write-Output "4) Try filter pppoe.code==0x07 :"
(& $ts -r $Pcap -Y "pppoe.code==0x07" 2>$null | Measure-Object).Count
Write-Output "5) Try filter pppoed.code==0x07 :"
(& $ts -r $Pcap -Y "pppoed.code==0x07" 2>$null | Measure-Object).Count
Write-Output "6) Try filter pppoe.code==7 (decimal):"
(& $ts -r $Pcap -Y "pppoe.code==7" 2>$null | Measure-Object).Count

Write-Output "7) Dump ALL pppoe/pppoed frames with their -V lines that mention Code/Type:"
$fn=(& $ts -r $Pcap -Y "pppoe || pppoed" -T fields -e frame.number 2>$null | Select-Object -First 1)
Write-Output ("   first pppoe frame = " + $fn)
if($fn){ & $ts -r $Pcap -Y "frame.number==$fn" -V 2>$null | Select-String -Pattern 'PPPoE|Code|Version|Type|Session|Active Discovery|Tag|Host-Uniq|AC-Name' }

Write-Output "8) list actual field names for that frame (glossary approach) -G ? too big; use -Tpdml keys:"
if($fn){ & $ts -r $Pcap -Y "frame.number==$fn" -T pdml 2>$null | Select-String -Pattern 'name="pppoe' | Select-Object -First 30 }

Write-Output "==================== END FIELD DIAGNOSIS ===================="
