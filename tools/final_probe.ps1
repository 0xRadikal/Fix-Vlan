$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$cr=Get-Content C:\Windows\Temp\pc.txt
$v=827
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId $v | Out-Null
Start-Sleep 3
$gm=(Get-NetAdapter -IncludeHidden | Where {$_.Name -eq 'vEthernet (MonTrunk)'}).InterfaceGuid
$ifm="\Device\NPF_$gm"
$pm="C:\Windows\Temp\finalprobe.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue
# capture with pppoe filter only, 30s
$cm=Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:30','-f','ether proto 0x8863 or ether proto 0x8864') -PassThru -WindowStyle Hidden
Start-Sleep 6
Write-Output "capture ready, dialing..."
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep 2
$d = rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
$dtxt = ([string]::Join(' ',$d) -replace '\s+',' ')
Write-Output ("dial result: " + $dtxt)
Start-Sleep 8
rasdial "Broadband Connection" /disconnect | Out-Null
Wait-Process -Id $cm.Id -Timeout 32 -ErrorAction SilentlyContinue
Start-Sleep 1
$total=(& $ts -r $pm 2>$null | Measure-Object).Count
Write-Output "PPPoE frames captured (filtered): $total"
Write-Output "--- every PPPoE frame: code | vlan | src | dst ---"
& $ts -r $pm -T fields -e pppoed.code -e vlan.id -e eth.src -e eth.dst 2>$null
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged | Out-Null
Write-Output "restored untagged"
