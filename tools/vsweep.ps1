param([string]$Mode='access', [int]$Vlan=827)
. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'
$dc=(Get-FvDumpcap)
$ts=(Get-FvTshark)

# 1) set VLAN on main vNIC
if($Mode -eq 'untagged'){
  Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged
  $label="UNTAGGED"
} else {
  Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId $Vlan
  $label="VLAN-$Vlan"
}
Start-Sleep 4
$vlnow = (Get-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827')
Write-Output "=== TESTING $label | mode=$($vlnow.OperationMode) accessVlan=$($vlnow.AccessVlanId) ==="

# 2) capture on MonTrunk (pure sniffer, trunk)
$gm=(Get-NetAdapter -IncludeHidden | Where-Object {$_.Name -eq 'vEthernet (MonTrunk)'}).InterfaceGuid
$ifm="\Device\NPF_$gm"
$pm="C:\Windows\Temp\sweep_$($label).pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue
$cm=Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:20') -PassThru -WindowStyle Hidden
Start-Sleep 5

# 3) dial twice
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep 1
$cr=Get-Content C:\Windows\Temp\pc.txt
$d1=rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
$r1=([string]::Join(' ',$d1) -replace '\s+',' ' -replace 'For more help.*','')
Start-Sleep 3
if($r1 -notmatch 'Successfully|connected'){
  rasdial "Broadband Connection" /disconnect | Out-Null
  Start-Sleep 1
  $d2=rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
  # BUGFIX: the retry result used to be captured into $d2 and then thrown away,
  # so the report below always showed the FIRST (failed) attempt even when the
  # retry succeeded. Recompute $r1 from the retry so the output is truthful.
  $r1=([string]::Join(' ',$d2) -replace '\s+',' ' -replace 'For more help.*','') + '  [retry]'
}
Write-Output "dial: $r1"

Wait-Process -Id $cm.Id -Timeout 26 -ErrorAction SilentlyContinue
Start-Sleep 2

# 4) analyze
$total=(& $ts -r $pm -T fields -e frame.number 2>$null | Measure-Object).Count
Write-Output "trunk total frames: $total"
Write-Output "--- our PADI (from $srcmac) : code + vlan ---"
& $ts -r $pm -Y "eth.src==$srcmac && pppoed" -T fields -e frame.number -e pppoe.code -e vlan.id 2>$null
Write-Output "--- ANY PADO(0x07) or PADS(0x65) INBOUND ---"
& $ts -r $pm -Y "pppoe.code==0x07 || pppoe.code==0x65" -T fields -e frame.number -e pppoe.code -e vlan.id -e eth.src 2>$null
$pado=(& $ts -r $pm -Y "pppoe.code==0x07" 2>$null | Measure-Object).Count
Write-Output "=== RESULT $label : PADO_count=$pado ==="
