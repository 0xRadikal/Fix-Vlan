. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'
$ts=(Get-FvTshark)
$srcmac = Get-FvSrcMac
foreach($f in (Get-ChildItem C:\Windows\Temp\ms_*.pcapng | Sort-Object Name)){
  $v = ($f.BaseName -replace 'ms_','')
  $pm=$f.FullName
  $total = (& $ts -r $pm -T fields -e frame.number 2>$null | Measure-Object).Count
  $padiTagged = (& $ts -r $pm -Y "eth.src==$srcmac && pppoe.code==0x09 && vlan.id==$v" -T fields -e frame.number 2>$null | Measure-Object).Count
  $padiAny = (& $ts -r $pm -Y "eth.src==$srcmac && pppoe.code==0x09" -T fields -e frame.number 2>$null | Measure-Object).Count
  $pado = (& $ts -r $pm -Y "pppoe.code==0x07" -T fields -e frame.number 2>$null | Measure-Object).Count
  $inbound = (& $ts -r $pm -Y "pppoed && eth.src!=$srcmac" -T fields -e frame.number 2>$null | Measure-Object).Count
  Write-Output ("VLAN {0,5} | frames={1,4} | PADI_any={2} PADI_tagged={3} | PADO={4} | inboundPPPoED={5}" -f $v,$total,$padiAny,$padiTagged,$pado,$inbound)
}
