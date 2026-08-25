param([string]$Vlans='838,300')
$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$srcmac='<REDACTED_MAC>'
$montrunk='00:15:5d:96:e3:00'
$cr=Get-Content C:\Windows\Temp\pc.txt
$gm=(Get-NetAdapter -IncludeHidden | Where {$_.Name -eq 'vEthernet (MonTrunk)'}).InterfaceGuid
$ifm="\Device\NPF_$gm"
$list = $Vlans -split ',' | ForEach-Object { [int]$_.Trim() }
foreach($v in $list){
  Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId $v | Out-Null
  Start-Sleep 2
  $pm="C:\Windows\Temp\q_$v.pcapng"
  Remove-Item $pm -ErrorAction SilentlyContinue
  $cm=Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:12') -PassThru -WindowStyle Hidden
  Start-Sleep 3
  rasdial "Broadband Connection" /disconnect | Out-Null
  Start-Sleep 1
  rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1 | Out-Null
  Start-Sleep 3
  rasdial "Broadband Connection" /disconnect | Out-Null
  Start-Sleep 1
  rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1 | Out-Null
  Wait-Process -Id $cm.Id -Timeout 14 -ErrorAction SilentlyContinue
  Start-Sleep 1
  $padiTag = (& $ts -r $pm -Y "eth.src==$srcmac && pppoed.code==0x09 && vlan.id==$v" 2>$null | Measure-Object).Count
  $pado    = (& $ts -r $pm -Y "pppoed.code==0x07" 2>$null | Measure-Object).Count
  $inReal  = (& $ts -r $pm -Y "pppoed && eth.src!=$srcmac && eth.src!=$montrunk" 2>$null | Measure-Object).Count
  Write-Output ("VLAN {0,5} | PADI_tagged_ok={1} | PADO={2} | inbound_real_PPPoED={3}" -f $v,$padiTag,$pado,$inReal)
}
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged | Out-Null
Write-Output "DONE"
