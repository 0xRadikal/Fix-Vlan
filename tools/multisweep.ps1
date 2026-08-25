param([string]$Vlans='838,10,11,20,100')
$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$srcmac='<REDACTED_MAC>'
$cr=Get-Content C:\Windows\Temp\pc.txt
$gm=(Get-NetAdapter -IncludeHidden | Where {$_.Name -eq 'vEthernet (MonTrunk)'}).InterfaceGuid
$ifm="\Device\NPF_$gm"

$list = $Vlans -split ',' | ForEach-Object { [int]$_.Trim() }
$results = @()

foreach($v in $list){
  Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId $v | Out-Null
  Start-Sleep 3
  $vlnow = (Get-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827')
  $pm="C:\Windows\Temp\ms_$v.pcapng"
  Remove-Item $pm -ErrorAction SilentlyContinue
  $cm=Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:14') -PassThru -WindowStyle Hidden
  Start-Sleep 4
  rasdial "Broadband Connection" /disconnect | Out-Null
  Start-Sleep 1
  $d1=rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
  Start-Sleep 4
  rasdial "Broadband Connection" /disconnect | Out-Null
  Wait-Process -Id $cm.Id -Timeout 16 -ErrorAction SilentlyContinue
  Start-Sleep 1
  # our PADI count with correct tag
  $padiTagged = (& $ts -r $pm -Y "eth.src==$srcmac && pppoed.code==0x09 && vlan.id==$v" -T fields -e frame.number 2>$null | Measure-Object).Count
  # any inbound PADO
  $pado = (& $ts -r $pm -Y "pppoed.code==0x07" -T fields -e frame.number 2>$null | Measure-Object).Count
  # any inbound PPPoED at all not from us
  $inbound = (& $ts -r $pm -Y "pppoed && eth.src!=$srcmac" -T fields -e frame.number 2>$null | Measure-Object).Count
  Write-Output ("VLAN {0,5} | mode={1} access={2} | PADI_tagged={3} | PADO={4} | inboundPPPoED={5}" -f $v,$vlnow.OperationMode,$vlnow.AccessVlanId,$padiTagged,$pado,$inbound)
}
Write-Output "SWEEP_DONE"
