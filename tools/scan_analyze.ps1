param([string]$Pcap="")
. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'
$ts=(Get-FvTshark)
$srcmac = Get-FvSrcMac
if($Pcap -eq ""){ $Pcap = (Get-ChildItem C:\Windows\Temp\scan_*.pcapng | Sort-Object LastWriteTime | Select-Object -Last 1).FullName }
Write-Output ("analyzing: " + $Pcap)
$total=(& $ts -r $Pcap 2>$null | Measure-Object).Count
Write-Output ("total frames: " + $total)

# NOTE (Wireshark 4.6.x): protocol filter is 'pppoed' but the CODE field is 'pppoe.code'.
#   PADO=0x07, PADS=0x65, PADI=0x09, PADR=0x19, PADT=0xa7. Host-Uniq = pppoed.tags.host_uniq.
# 1) Any PADO (0x07) or PADS (0x65) inbound (not from us) = SUCCESS signal
Write-Output "===== INBOUND PADO(0x07)/PADS(0x65) (server replies) ====="
& $ts -r $Pcap -Y "(pppoe.code==0x07 || pppoe.code==0x65) && eth.src!=$srcmac" -T fields -e frame.number -e pppoe.code -e vlan.id -e eth.src -e pppoed.tags.host_uniq 2>$null

# 1b) ALSO show any PADO/PADS regardless of src (in case reflection changes src)
Write-Output "===== ANY PADO(0x07)/PADS(0x65) (any src) ====="
& $ts -r $Pcap -Y "(pppoe.code==0x07 || pppoe.code==0x65)" -T fields -e frame.number -e pppoe.code -e vlan.id -e eth.src -e pppoed.tags.host_uniq 2>$null

# 2) ANY inbound PPPoE discovery not from our MAC (broader net)
Write-Output "===== ANY inbound PPPoED not from our MAC ====="
& $ts -r $Pcap -Y "pppoed && eth.src!=$srcmac" -T fields -e frame.number -e pppoe.code -e vlan.id -e eth.src 2>$null | Select-Object -First 50

# 3) counts (CORRECTED field names)
$pado=(& $ts -r $Pcap -Y "pppoe.code==0x07" 2>$null | Measure-Object).Count
$pads=(& $ts -r $Pcap -Y "pppoe.code==0x65" 2>$null | Measure-Object).Count
$padt=(& $ts -r $Pcap -Y "pppoe.code==0xa7" 2>$null | Measure-Object).Count
$inany=(& $ts -r $Pcap -Y "pppoed && eth.src!=$srcmac" 2>$null | Measure-Object).Count
$ourpadi=(& $ts -r $Pcap -Y "eth.src==$srcmac && eth.type==0x8100 && vlan.etype==0x8863" 2>$null | Measure-Object).Count
Write-Output ("SUMMARY our_tagged_PADI=$ourpadi PADO=$pado PADS=$pads PADT=$padt inbound_any_pppoed=$inany")
