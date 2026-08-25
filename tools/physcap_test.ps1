param([int]$Vlan=827)
$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$srcmac='<REDACTED_MAC>'
$cr=Get-Content C:\Windows\Temp\pc.txt

# 1) Disable MonTrunk so RAS cannot dial on it (PPPoE ignores L3 bindings, only way is disable)
Disable-NetAdapter -Name 'vEthernet (MonTrunk)' -Confirm:$false | Out-Null
Start-Sleep 2

# 2) Set VLAN on main vNIC
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId $Vlan | Out-Null
Start-Sleep 3
$vlnow = (Get-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827')
Write-Output "=== VLAN=$Vlan mode=$($vlnow.OperationMode) access=$($vlnow.AccessVlanId) | MonTrunk disabled ==="

# 3) Capture on PHYSICAL Realtek (outside vSwitch) - should see the tag the vSwitch adds
$gp=(Get-NetAdapter -IncludeHidden | Where {$_.Name -eq 'Ethernet'}).InterfaceGuid
$ifp="\Device\NPF_$gp"
$pp="C:\Windows\Temp\phys_$Vlan.pcapng"
Remove-Item $pp -ErrorAction SilentlyContinue
$cp=Start-Process -FilePath $dc -ArgumentList @('-i',$ifp,'-w',$pp,'-a','duration:16') -PassThru -WindowStyle Hidden
Start-Sleep 4

# 4) dial
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep 1
$d1=rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
$r1=([string]::Join(' ',$d1) -replace '\s+',' ' -replace 'For more help.*','')
Start-Sleep 4
rasdial "Broadband Connection" /disconnect | Out-Null
Write-Output "dial: $r1"
Wait-Process -Id $cp.Id -Timeout 18 -ErrorAction SilentlyContinue
Start-Sleep 1

# 5) analyze physical capture
$total = (& $ts -r $pp -T fields -e frame.number 2>$null | Measure-Object).Count
Write-Output "phys total frames: $total"
Write-Output "--- our PADI (0x09) : frame,vlan,ethtype,src ---"
& $ts -r $pp -Y "eth.src==$srcmac && pppoed.code==0x09" -T fields -e frame.number -e vlan.id -e eth.type -e eth.src 2>$null
Write-Output "--- ANY inbound PADO(0x07)/PADS(0x65) ---"
& $ts -r $pp -Y "pppoed.code==0x07 || pppoed.code==0x65" -T fields -e frame.number -e pppoed.code -e vlan.id -e eth.src 2>$null
$pado=(& $ts -r $pp -Y "pppoed.code==0x07" 2>$null | Measure-Object).Count
$anyIn=(& $ts -r $pp -Y "pppoed && eth.src!=$srcmac" 2>$null | Measure-Object).Count
Write-Output "=== RESULT VLAN=$Vlan PADO=$pado otherPPPoED=$anyIn ==="

# 6) re-enable MonTrunk + restore untagged
Enable-NetAdapter -Name 'vEthernet (MonTrunk)' -Confirm:$false | Out-Null
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged | Out-Null
Write-Output "restored: MonTrunk enabled, main vNIC untagged"
