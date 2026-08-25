. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'
$dc=(Get-FvDumpcap)
$ts=(Get-FvTshark)
$gm = (Get-NetAdapter -IncludeHidden | Where-Object {$_.Name -match 'MonTrunk'}).InterfaceGuid
$ifm = "\Device\NPF_$gm"
$pm="C:\Windows\Temp\bmon2.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue
# start capture, give it 5s to fully init
$cm = Start-Process -FilePath $dc -ArgumentList @('-i',$ifm,'-w',$pm,'-a','duration:22') -PassThru -WindowStyle Hidden
Start-Sleep 5
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep 1
$cr = Get-Content C:\Windows\Temp\pc.txt
# dial TWICE to generate multiple PADI bursts
$d1 = rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
Start-Sleep 3
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep 1
$d2 = rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
# BUGFIX: only dial1 used to be reported even though a second dial was made.
Write-Output "=== dial1: $([string]::Join(' ',$d1) -replace '\s+',' ' -replace 'For more help.*','')"
Write-Output "=== dial2: $([string]::Join(' ',$d2) -replace '\s+',' ' -replace 'For more help.*','')"
Wait-Process -Id $cm.Id -Timeout 28 -ErrorAction SilentlyContinue
Start-Sleep 2
Write-Output "=== MonTrunk total frames: $((& $ts -r $pm -T fields -e frame.number 2>$null | Measure-Object).Count) ==="
Write-Output "=== ALL PPPoE frames on trunk (code + vlan + src) ==="
& $ts -r $pm -Y "pppoed" -T fields -e frame.number -e pppoe.code -e vlan.id -e eth.src 2>$null
Write-Output "=== PADO(0x07)? ==="
& $ts -r $pm -Y "pppoe.code==0x07" -T fields -e frame.number -e vlan.id -e eth.src 2>$null
Write-Output "=== distinct vlan ids ==="
& $ts -r $pm -Y "vlan" -T fields -e vlan.id 2>$null | Sort-Object -Unique
