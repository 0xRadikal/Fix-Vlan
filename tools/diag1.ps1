$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$if='\Device\NPF_{F9893F43-53C1-407A-95EC-B62E182DAF62}'
$pcap="C:\Windows\Temp\diag1.pcapng"
Remove-Item $pcap -ErrorAction SilentlyContinue
# start capture in background
$cap = Start-Process -FilePath $dc -ArgumentList @('-i',$if,'-w',$pcap,'-a','duration:18') -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 3
# hang up any existing, then dial
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep -Seconds 1
$cr = Get-Content C:\Windows\Temp\pc.txt
$dial = rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
Write-Output "### DIAL RESULT ###"
Write-Output ($dial -join "`n")
# wait for capture to finish
Wait-Process -Id $cap.Id -Timeout 25 -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
Write-Output "### PPPoE Discovery frames (0x8863) ###"
& $ts -r $pcap -Y "pppoed" -T fields -e frame.number -e eth.src -e eth.dst -e pppoed.code -e vlan.id 2>$null
Write-Output "### Frame count total ###"
(& $ts -r $pcap -T fields -e frame.number 2>$null | Measure-Object).Count
Write-Output "### Any VLAN tags at all? ###"
& $ts -r $pcap -Y "vlan" -T fields -e frame.number -e vlan.id 2>$null | Select-Object -First 5
