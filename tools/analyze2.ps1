. "$PSScriptRoot\fvconfig.ps1"
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$ts=(Get-FvTshark)
$cap="C:\Windows\Temp\pppoe1.pcapng"
Write-Output "### جزئیات فریم‌های PPPoE Discovery ###"
& $ts -r $cap -Y "pppoed" -T fields -e frame.number -e eth.src -e eth.dst -e eth.type -e vlan.id -e pppoe.code 2>&1
Write-Output "### کد PPPoE (0x09=PADI 0x07=PADO 0x19=PADR 0x65=PADS) ###"
& $ts -r $cap -Y "pppoed" -V 2>&1 | Select-String -Pattern "Code:|VLAN|802.1Q|Type:|Version|Session ID" | Select-Object -First 20
