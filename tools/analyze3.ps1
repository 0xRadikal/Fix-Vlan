. "$PSScriptRoot\fvconfig.ps1"
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$ts=(Get-FvTshark)
$cap="C:\Windows\Temp\pppoe2.pcapng"
Write-Output "### Protocol hierarchy ###"
& $ts -r $cap -q -z io,phs 2>&1 | Select-String "frames:" | Select-Object -First 15
Write-Output "### فریم‌های PPPoE: VLAN و Code ###"
& $ts -r $cap -Y "pppoed" -T fields -e frame.number -e vlan.id -e eth.src -e eth.dst -e pppoe.code 2>&1
Write-Output "### آیا PADO آمد؟ (جستجوی همه Codeها) ###"
& $ts -r $cap -Y "pppoed" -V 2>&1 | Select-String -Pattern "Code:|802.1Q|ID: 8|VLAN" | Select-Object -First 15
