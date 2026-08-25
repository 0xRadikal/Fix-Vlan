. "$PSScriptRoot\fvconfig.ps1"
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$dc=(Get-FvDumpcap)
Write-Output "### dumpcap version ###"
& $dc -v 2>&1 | Select-Object -First 1
Write-Output "### اینترفیس‌های capture (شماره و نام) ###"
& $dc -D 2>&1
