. "$PSScriptRoot\fvconfig.ps1"
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$ts=(Get-FvTshark)
$cap="C:\Windows\Temp\pppoe1.pcapng"
Write-Output "### تعداد کل بسته‌ها ###"
& $ts -r $cap -q -z io,phs 2>&1 | Select-Object -First 30
