. "$PSScriptRoot\fvconfig.ps1"
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$dc=(Get-FvDumpcap)
$if=(Get-FvNpcapDevicePhysical)
$cap="C:\Windows\Temp\t.pcapng"
Remove-Item $cap -EA SilentlyContinue
# تست dumpcap با خروجی خطا به فایل
$err="C:\Windows\Temp\dcerr.txt"
$p=Start-Process -FilePath $dc -ArgumentList @('-i',$if,'-w',$cap,'-a','duration:3') -PassThru -WindowStyle Hidden -RedirectStandardError $err
$p.WaitForExit(8000) | Out-Null
Write-Output "exited=$($p.HasExited) exitcode=$($p.ExitCode)"
Write-Output "### stderr dumpcap ###"
Get-Content $err -EA SilentlyContinue | Select-Object -First 15
Write-Output "### file ###"
if(Test-Path $cap){ "SIZE=" + (Get-Item $cap).Length } else { "NO_FILE" }
