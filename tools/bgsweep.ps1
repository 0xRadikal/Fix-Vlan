$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$srcmac='<REDACTED_MAC>'
$cr=Get-Content C:\Windows\Temp\pc.txt
$out="C:\Windows\Temp\sweep_result.txt"
"SWEEP START $(Get-Date -Format s)" | Set-Content $out

# Common Iranian FTTH ISP VLANs + already-tested for completeness
$list = @(827, 838, 100, 101, 102, 110, 200, 300, 301, 302, 500, 501, 502, 600, 700, 800, 900, 1000, 1001, 1002, 40, 50, 6, 7, 8, 9, 35, 36, 3011, 3012)

$gm=(Get-NetAdapter -IncludeHidden | Where {$_.Name -eq 'vEthernet (MonTrunk)'}).InterfaceGuid
$ifm="\Device\NPF_$gm"

foreach($v in $list){
  Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId $v | Out-Null
  Start-Sleep 2
  $pm="C:\Windows\Temp\sw_$v.pcapng"
  Remove-Item $pm -ErrorAction SilentlyContinue
  $cm=Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:9') -PassThru -WindowStyle Hidden
  Start-Sleep 2
  rasdial "Broadband Connection" /disconnect | Out-Null
  Start-Sleep 1
  rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1 | Out-Null
  Start-Sleep 3
  rasdial "Broadband Connection" /disconnect | Out-Null
  Wait-Process -Id $cm.Id -Timeout 12 -ErrorAction SilentlyContinue
  Start-Sleep 1
  $padiTag = (& $ts -r $pm -Y "eth.src==$srcmac && pppoed.code==0x09 && vlan.id==$v" -T fields -e frame.number 2>$null | Measure-Object).Count
  $pado    = (& $ts -r $pm -Y "pppoed.code==0x07" -T fields -e frame.number 2>$null | Measure-Object).Count
  $pads    = (& $ts -r $pm -Y "pppoed.code==0x65" -T fields -e frame.number 2>$null | Measure-Object).Count
  $inPPPoE = (& $ts -r $pm -Y "pppoed && eth.src!=$srcmac && eth.src!=00:15:5d:96:e3:00" -T fields -e frame.number 2>$null | Measure-Object).Count
  ("VLAN {0,5} | PADI_tagged={1} | PADO={2} | PADS={3} | inbound_real_PPPoED={4}" -f $v,$padiTag,$pado,$pads,$inPPPoE) | Add-Content $out
}
# restore
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged | Out-Null
"SWEEP DONE $(Get-Date -Format s)" | Add-Content $out
