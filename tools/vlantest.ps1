[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$if="\Device\NPF_{F9893F43-53C1-407A-95EC-B62E182DAF62}"
$cap="C:\Windows\Temp\vlantest.pcapng"
Remove-Item $cap -EA SilentlyContinue
# capture و همزمان ترافیک تولید کن (ping به gateway که ARP/traffic بسازد)
$p1=Start-Process -FilePath $dc -ArgumentList @('-i',$if,'-w',$cap,'-a','duration:8') -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 1
# پاک کردن ARP و ping تا ترافیک تازه بسازیم
arp -d * 2>&1 | Out-Null
ping -n 3 192.168.100.1 2>&1 | Out-Null
ping -n 2 192.168.100.55 2>&1 | Out-Null
$p1.WaitForExit(11000) | Out-Null
Write-Output "### آیا هر بسته‌ای VLAN tag دارد؟ (شمارش) ###"
$vlanCount = (& $ts -r $cap -Y "vlan" 2>&1 | Measure-Object).Count
$totalCount = (& $ts -r $cap 2>&1 | Measure-Object).Count
Write-Output "کل بسته‌ها: $totalCount | بسته‌های VLAN-tagged: $vlanCount"
Write-Output "### نمونه VLAN IDها اگر وجود دارد ###"
& $ts -r $cap -Y "vlan" -T fields -e vlan.id 2>&1 | Sort-Object -Unique | Select -First 5
Write-Output "### آیا Npcap تگ سخت‌افزاری را می‌بیند؟ (بررسی چند فریم اول) ###"
& $ts -r $cap -c 5 -T fields -e frame.number -e eth.type -e vlan.id 2>&1
