[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$ts="C:\Program Files\Wireshark\tshark.exe"
$cap="C:\Windows\Temp\pppoe1.pcapng"
Write-Output "### تعداد کل بسته‌ها ###"
& $ts -r $cap -q -z io,phs 2>&1 | Select -First 30
