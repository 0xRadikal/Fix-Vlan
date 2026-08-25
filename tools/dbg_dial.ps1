param([int]$Vlan=827)
$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$cr=Get-Content C:\Windows\Temp\pc.txt

# ensure MonTrunk enabled (sniffer)
Enable-NetAdapter -Name 'vEthernet (MonTrunk)' -Confirm:$false | Out-Null
Start-Sleep 2
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId $Vlan | Out-Null
Start-Sleep 3
$vlnow = (Get-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827')
Write-Output "=== VLAN=$Vlan mode=$($vlnow.OperationMode) access=$($vlnow.AccessVlanId) ==="

$gm=(Get-NetAdapter -IncludeHidden | Where {$_.Name -eq 'vEthernet (MonTrunk)'}).InterfaceGuid
$ifm="\Device\NPF_$gm"
$pm="C:\Windows\Temp\dbg_$Vlan.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue
$cm=Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:16') -PassThru -WindowStyle Hidden
Start-Sleep 4

rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep 1
$d1=rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
$r1=([string]::Join(' ',$d1) -replace '\s+',' ' -replace 'For more help.*','')
Start-Sleep 4
rasdial "Broadband Connection" /disconnect | Out-Null
Write-Output "dial: $r1"
Wait-Process -Id $cm.Id -Timeout 18 -ErrorAction SilentlyContinue
Start-Sleep 1

$total=(& $ts -r $pm -T fields -e frame.number 2>$null | Measure-Object).Count
Write-Output "trunk total frames: $total"
Write-Output "--- ALL PPPoED frames: frame | code | vlan | ethtype | src -> dst ---"
& $ts -r $pm -Y "pppoed" -T fields -e frame.number -e pppoed.code -e vlan.id -e eth.type -e eth.src -e eth.dst 2>$null
Write-Output "--- distinct src MACs sending PADI ---"
& $ts -r $pm -Y "pppoed.code==0x09" -T fields -e eth.src 2>$null | Sort-Object -Unique
