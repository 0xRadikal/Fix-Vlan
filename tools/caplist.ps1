[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
Write-Output "### dumpcap version ###"
& $dc -v 2>&1 | Select -First 1
Write-Output "### اینترفیس‌های capture (شماره و نام) ###"
& $dc -D 2>&1
