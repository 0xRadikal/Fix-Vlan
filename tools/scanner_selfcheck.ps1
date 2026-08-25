param([string]$Pcap="C:\Windows\Temp\scan_801_1600.pcapng")
$ErrorActionPreference='SilentlyContinue'
$ts="C:\Program Files\Wireshark\tshark.exe"
$srcmac='<REDACTED_MAC>'
Write-Output "==================== SCANNER SELF-CHECK ===================="
Write-Output ("pcap: " + $Pcap)

# A) Total + our outbound tagged PADI count/structure
$total=(& $ts -r $Pcap 2>$null | Measure-Object).Count
Write-Output ("A) total frames: " + $total)

# B) Decode ONE of our PADI fully to PROVE it is a valid PADI (code 0x09) with VLAN tag + Host-Uniq + Service-Name
Write-Output "B) ==== FULL DECODE of first OUTBOUND frame from our MAC (structure proof) ===="
$firstnum=(& $ts -r $Pcap -Y "eth.src==$srcmac" -T fields -e frame.number 2>$null | Select-Object -First 1)
if($firstnum){ & $ts -r $Pcap -Y "frame.number==$firstnum" -V 2>$null | Select-String -Pattern 'Type|Code|Version|Session|Vlan|VLAN|802.1Q|PPPoE|Host-Uniq|Service-Name|Tag' | Select-Object -First 25 }

# C) Confirm our PADIs really carry: eth.type 0x8100, inner pppoed.code==0x09, vlan varies, host_uniq present
Write-Output "C) ==== our PADI fields (first 5): vlan.id | pppoed.code | host_uniq ===="
& $ts -r $Pcap -Y "eth.src==$srcmac && pppoed" -T fields -e frame.number -e vlan.id -e pppoed.code -e pppoed.tag.host_uniq 2>$null | Select-Object -First 5
Write-Output "C2) ==== our PADI fields (last 5) ===="
& $ts -r $Pcap -Y "eth.src==$srcmac && pppoed" -T fields -e frame.number -e vlan.id -e pppoed.code -e pppoed.tag.host_uniq 2>$null | Select-Object -Last 5

# D) POSITIVE CONTROL: prove capture DOES receive INBOUND frames (not-our-MAC). If we can see OLT/other inbound
#    traffic, the capture path is proven to deliver inbound replies. Zero inbound-of-any-kind would be suspicious.
Write-Output "D) ==== INBOUND frames NOT from our MAC (proves capture sees inbound) ===="
$inb=(& $ts -r $Pcap -Y "eth.src!=$srcmac" 2>$null | Measure-Object).Count
Write-Output ("D) inbound (not our MAC) frame count: " + $inb)
Write-Output "D2) sample inbound protocols/sources (first 15):"
& $ts -r $Pcap -Y "eth.src!=$srcmac" -T fields -e frame.number -e eth.src -e eth.type -e _ws.col.Protocol 2>$null | Select-Object -First 15

# E) Any frame with pppoed.code that is NOT 0x09 (i.e. a reply of any kind anywhere)
Write-Output "E) ==== ANY pppoed.code != 0x09 (any reply-type PPPoE discovery) ===="
& $ts -r $Pcap -Y "pppoed && pppoed.code!=0x09" -T fields -e frame.number -e eth.src -e pppoed.code -e vlan.id 2>$null | Select-Object -First 20
$reply=(& $ts -r $Pcap -Y "pppoed && pppoed.code!=0x09" 2>$null | Measure-Object).Count
Write-Output ("E) reply-type pppoed count: " + $reply)

Write-Output "==================== END SELF-CHECK ===================="
