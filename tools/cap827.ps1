. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'
$dc=(Get-FvDumpcap)
$ts=(Get-FvTshark)
# capture on the PHYSICAL Realtek (below the vSwitch) - should show the tag applied by vSwitch
$ifphys=(Get-FvNpcapDevicePhysical)
$pcap="C:\Windows\Temp\cap827.pcapng"
Remove-Item $pcap -ErrorAction SilentlyContinue
$cap = Start-Process -FilePath $dc -ArgumentList @('-i',$ifphys,'-w',$pcap,'-a','duration:16') -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 3
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep -Seconds 1
$cr = Get-Content C:\Windows\Temp\pc.txt
$dial = rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
Write-Output "### dial: $([string]::Join(' ',$dial) -replace '\s+',' ')"
Wait-Process -Id $cap.Id -Timeout 22 -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
Write-Output "### PPPoE Discovery frames with VLAN info ###"
& $ts -r $pcap -Y "pppoed" -T fields -e frame.number -e vlan.id -e eth.src -e eth.dst -e pppoe.code 2>$null
Write-Output "### Count of VLAN-tagged frames total ###"
(& $ts -r $pcap -Y "vlan" -T fields -e frame.number 2>$null | Measure-Object).Count
Write-Output "### distinct vlan.id values seen ###"
& $ts -r $pcap -Y "vlan" -T fields -e vlan.id 2>$null | Sort-Object -Unique
Write-Output "### did any PADO (code 0x07) arrive? ###"
& $ts -r $pcap -Y "pppoe.code==0x07" -T fields -e frame.number -e eth.src 2>$null
