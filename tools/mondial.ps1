$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
# find MonTrunk NPF device
$g = (Get-NetAdapter -IncludeHidden | Where {$_.Name -match 'MonTrunk'}).InterfaceGuid
$ifm = "\Device\NPF_$g"
Write-Output "MonTrunk dev = $ifm"
$pm="C:\Windows\Temp\mon.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue
$cm = Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:16') -PassThru -WindowStyle Hidden
Start-Sleep 3
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep 1
$cr = Get-Content C:\Windows\Temp\pc.txt
$dial = rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
Write-Output "### dial: $([string]::Join(' ',$dial) -replace '\s+',' ')"
Wait-Process -Id $cm.Id -Timeout 22 -ErrorAction SilentlyContinue
Start-Sleep 2
Write-Output "### PPPoE frames on TRUNK monitor (should show vlan.id if tagged) ###"
& $ts -r $pm -Y "pppoed" -T fields -e frame.number -e vlan.id -e pppoed.code -e eth.src 2>$null
Write-Output "### total pppoe frames: $((& $ts -r $pm -Y 'pppoed' 2>$null | Measure-Object).Count) ###"
Write-Output "### ANY PADO(0x07)? ###"
& $ts -r $pm -Y "pppoed.code==0x07" -T fields -e frame.number -e vlan.id -e eth.src 2>$null
Write-Output "### distinct vlan ids seen on trunk ###"
& $ts -r $pm -Y "vlan" -T fields -e vlan.id 2>$null | Sort-Object -Unique
Write-Output "### total frames on trunk: $((& $ts -r $pm -T fields -e frame.number 2>$null | Measure-Object).Count) ###"
