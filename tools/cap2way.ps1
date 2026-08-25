$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$ifv='\Device\NPF_{52A022E9-C04F-4F42-86DC-DC835691EF51}'   # vEthernet 827
$ifp='\Device\NPF_{F9893F43-53C1-407A-95EC-B62E182DAF62}'   # physical
$pv="C:\Windows\Temp\capv.pcapng"; $pp="C:\Windows\Temp\capp.pcapng"
Remove-Item $pv,$pp -ErrorAction SilentlyContinue
$cv = Start-Process -FilePath $dc -ArgumentList @('-i',$ifv,'-w',$pv,'-a','duration:16') -PassThru -WindowStyle Hidden
$cp = Start-Process -FilePath $dc -ArgumentList @('-i',$ifp,'-w',$pp,'-a','duration:16') -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 3
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep -Seconds 1
$cr = Get-Content C:\Windows\Temp\pc.txt
$dial = rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
Write-Output "### dial: $([string]::Join(' ',$dial) -replace '\s+',' ')"
Wait-Process -Id $cv.Id -Timeout 22 -ErrorAction SilentlyContinue
Wait-Process -Id $cp.Id -Timeout 22 -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
Write-Output "### PADI seen on vEthernet-827 (above switch, pre-tag) ###"
& $ts -r $pv -Y "pppoed" -T fields -e frame.number -e vlan.id -e pppoed.code 2>$null
Write-Output "vEth pppoe frame count: $((& $ts -r $pv -Y 'pppoed' 2>$null | Measure-Object).Count)"
Write-Output "### PADI seen on PHYSICAL (below switch, should be tagged) ###"
& $ts -r $pp -Y "pppoed" -T fields -e frame.number -e vlan.id -e pppoed.code 2>$null
Write-Output "phys pppoe frame count: $((& $ts -r $pp -Y 'pppoed' 2>$null | Measure-Object).Count)"
Write-Output "### physical: any VLAN tag at all + which ids ###"
& $ts -r $pp -Y "vlan" -T fields -e vlan.id 2>$null | Sort-Object -Unique
Write-Output "### physical total frames ###"
(& $ts -r $pp -T fields -e frame.number 2>$null | Measure-Object).Count
