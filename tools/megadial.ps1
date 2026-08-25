$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$srcmac='<REDACTED_MAC>'
$montrunk='00:15:5d:96:e3:00'
$cr=Get-Content C:\Windows\Temp\pc.txt
$v=827
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId $v | Out-Null
Start-Sleep 4
$gm=(Get-NetAdapter -IncludeHidden | Where {$_.Name -eq 'vEthernet (MonTrunk)'}).InterfaceGuid
$ifm="\Device\NPF_$gm"
$pm="C:\Windows\Temp\megadial.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue
# NO capture filter (must see 0x8100-tagged PPPoE), 45s window
$cm=Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:45') -PassThru -WindowStyle Hidden
Start-Sleep 5
# hammer dial 6 times
for($i=0;$i -lt 6;$i++){
  rasdial "Broadband Connection" /disconnect | Out-Null
  Start-Sleep 1
  rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1 | Out-Null
  Start-Sleep 5
}
rasdial "Broadband Connection" /disconnect | Out-Null
Wait-Process -Id $cm.Id -Timeout 48 -ErrorAction SilentlyContinue
Start-Sleep 1
$total=(& $ts -r $pm 2>$null | Measure-Object).Count
Write-Output "total frames: $total"
$ourPadi = (& $ts -r $pm -Y "eth.src==$srcmac && pppoed.code==0x09" -T fields -e frame.number -e vlan.id 2>$null)
Write-Output ("--- OUR tagged PADI count: " + ($ourPadi | Measure-Object).Count + " ---")
$ourPadi | Select-Object -First 5
Write-Output "--- ANY PADO(0x07)/PADS(0x65) from anyone ---"
& $ts -r $pm -Y "pppoed.code==0x07 || pppoed.code==0x65" -T fields -e frame.number -e pppoed.code -e vlan.id -e eth.src 2>$null
$pado=(& $ts -r $pm -Y "pppoed.code==0x07" 2>$null | Measure-Object).Count
$realIn=(& $ts -r $pm -Y "pppoed && eth.src!=$srcmac && eth.src!=$montrunk" 2>$null | Measure-Object).Count
Write-Output "=== SUMMARY: our_PADI=$(($ourPadi|Measure-Object).Count) PADO=$pado inbound_real_PPPoED=$realIn ==="
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged | Out-Null
Write-Output "restored untagged"
