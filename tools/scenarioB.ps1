$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"

Write-Output "=== Ensure main vNIC is UNTAGGED (scenario B: PC untagged, ONT tags) ==="
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged
Start-Sleep 3
(Get-VMNetworkAdapterVlan -ManagementOS | Select VMNetworkAdapterName,OperationMode,AccessVlanId | Format-Table -AutoSize | Out-String).Trim()

# capture on MonTrunk (sees all tags) + on vEthernet-827 itself
$gm = (Get-NetAdapter -IncludeHidden | Where {$_.Name -match 'MonTrunk'}).InterfaceGuid
$ifm = "\Device\NPF_$gm"
$gv = (Get-NetAdapter -IncludeHidden | Where {$_.Name -eq 'vEthernet (PPPoE-VLAN827)'}).InterfaceGuid
$ifv = "\Device\NPF_$gv"
$pm="C:\Windows\Temp\bmon.pcapng"; $pv="C:\Windows\Temp\bvnic.pcapng"
Remove-Item $pm,$pv -ErrorAction SilentlyContinue
$cm = Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:18') -PassThru -WindowStyle Hidden
$cv = Start-Process -FilePath $dc -ArgumentList @('-i',$ifv,'-w',$pv,'-a','duration:18') -PassThru -WindowStyle Hidden
Start-Sleep 3
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep 1
$cr = Get-Content C:\Windows\Temp\pc.txt
$dial = rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
Write-Output "=== DIAL (untagged): $([string]::Join(' ',$dial) -replace '\s+',' ')"
Wait-Process -Id $cm.Id -Timeout 24 -ErrorAction SilentlyContinue
Wait-Process -Id $cv.Id -Timeout 24 -ErrorAction SilentlyContinue
Start-Sleep 2

Write-Output "=== On vEthernet-827 (what PC sends, untagged): PPPoE codes ==="
& $ts -r $pv -Y "pppoed" -T fields -e frame.number -e pppoed.code -e vlan.id -e eth.src -e eth.dst 2>$null
Write-Output "=== On MonTrunk (all tags): PPPoE frames + vlan ==="
& $ts -r $pm -Y "pppoed" -T fields -e frame.number -e pppoed.code -e vlan.id -e eth.src -e eth.dst 2>$null
Write-Output "=== MonTrunk: ANY PADO (0x07) from network? ==="
& $ts -r $pm -Y "pppoed.code==0x07" -T fields -e frame.number -e vlan.id -e eth.src 2>$null
Write-Output "=== MonTrunk: distinct vlan ids seen ==="
& $ts -r $pm -Y "vlan" -T fields -e vlan.id 2>$null | Sort-Object -Unique
