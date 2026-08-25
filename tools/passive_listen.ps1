$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ts="C:\Program Files\Wireshark\tshark.exe"
$mymac='<REDACTED_MAC>'
$montrunkmac='00:15:5d:96:e3:00'

# ensure MonTrunk enabled + trunk, main vNIC untagged (so we passively observe)
Enable-NetAdapter -Name 'vEthernet (MonTrunk)' -Confirm:$false | Out-Null
Start-Sleep 2
$gm=(Get-NetAdapter -IncludeHidden | Where {$_.Name -eq 'vEthernet (MonTrunk)'}).InterfaceGuid
$ifm="\Device\NPF_$gm"
$pm="C:\Windows\Temp\passive.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue
Write-Output "Listening passively 25s on MonTrunk (no dial)..."
$cm=Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:25') -PassThru -WindowStyle Hidden
Wait-Process -Id $cm.Id -Timeout 30 -ErrorAction SilentlyContinue
Start-Sleep 1

$total=(& $ts -r $pm -T fields -e frame.number 2>$null | Measure-Object).Count
Write-Output "total frames: $total"
Write-Output "--- distinct VLAN ids seen on wire ---"
& $ts -r $pm -T fields -e vlan.id 2>$null | Where-Object {$_ -ne ''} | Sort-Object -Unique
Write-Output "--- distinct EtherTypes ---"
& $ts -r $pm -T fields -e eth.type 2>$null | Sort-Object -Unique
Write-Output "--- INBOUND frames (not from us, not from MonTrunk): src | ethtype | vlan | proto ---"
& $ts -r $pm -Y "eth.src!=$mymac && eth.src!=$montrunkmac" -T fields -e eth.src -e eth.type -e vlan.id -e frame.protocols 2>$null | Sort-Object -Unique | Select-Object -First 40
