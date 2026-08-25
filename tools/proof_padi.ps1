$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$srcmac='<REDACTED_MAC>'
$cr=Get-Content C:\Windows\Temp\pc.txt
$v=827
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId $v | Out-Null
Start-Sleep 3
$gm=(Get-NetAdapter -IncludeHidden | Where {$_.Name -eq 'vEthernet (MonTrunk)'}).InterfaceGuid
$ifm="\Device\NPF_$gm"
$pm="C:\Windows\Temp\proof.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue
$cm=Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:22') -PassThru -WindowStyle Hidden
Start-Sleep 6
# dial 3 times spread out to guarantee PADI within capture window
for($i=0;$i -lt 3;$i++){
  rasdial "Broadband Connection" /disconnect | Out-Null
  Start-Sleep 1
  rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1 | Out-Null
  Start-Sleep 3
}
rasdial "Broadband Connection" /disconnect | Out-Null
Wait-Process -Id $cm.Id -Timeout 25 -ErrorAction SilentlyContinue
Start-Sleep 1
$total=(& $ts -r $pm 2>$null | Measure-Object).Count
Write-Output "total frames: $total"
Write-Output "--- our tagged PADI (src=realtek, code 0x09, vlan 827) ---"
& $ts -r $pm -Y "eth.src==$srcmac && pppoed.code==0x09" -T fields -e frame.number -e vlan.id -e eth.type 2>$null
Write-Output "--- ALL pppoed codes present ---"
& $ts -r $pm -Y "pppoed" -T fields -e pppoed.code -e eth.src 2>$null | Sort-Object -Unique
$pado=(& $ts -r $pm -Y "pppoed.code==0x07" 2>$null | Measure-Object).Count
Write-Output "PADO=$pado"
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged | Out-Null
Write-Output "restored untagged"
