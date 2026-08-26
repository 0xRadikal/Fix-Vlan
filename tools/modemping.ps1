. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
Write-Output "### ping timing to modem ###"
$r = Test-Connection $modemIp -Count 5 2>$null
$r | Select-Object @{n='ms';e={$_.ResponseTime}} | ForEach-Object { $_.ms }
Write-Output "### raw HTTP GET / timing ###"
$sw=[Diagnostics.Stopwatch]::StartNew()
try { $x=Invoke-WebRequest -Uri "http://$modemIp/" -UseBasicParsing -TimeoutSec 12; $sw.Stop(); Write-Output "GET / status=$($x.StatusCode) len=$($x.Content.Length) time=$($sw.ElapsedMilliseconds)ms" }
catch { $sw.Stop(); Write-Output "GET / FAILED after $($sw.ElapsedMilliseconds)ms : $($_.Exception.Message)" }
Write-Output "### GetRandCount timing ###"
$sw2=[Diagnostics.Stopwatch]::StartNew()
try { $y=Invoke-WebRequest -Uri "http://$modemIp/asp/GetRandCount.asp" -UseBasicParsing -TimeoutSec 12; $sw2.Stop(); Write-Output "randcount status=$($y.StatusCode) time=$($sw2.ElapsedMilliseconds)ms content=[$($y.Content.Trim())]" }
catch { $sw2.Stop(); Write-Output "randcount FAILED after $($sw2.ElapsedMilliseconds)ms" }
