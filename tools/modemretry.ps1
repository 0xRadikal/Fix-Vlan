. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
# wait a bit for modem web server to recover from prior locked sessions
Start-Sleep 8
Write-Output "### try TCP connect to port 80 ###"
$t = Test-NetConnection -ComputerName $modemIp -Port 80 -WarningAction SilentlyContinue
Write-Output "TCP80 succeeded = $($t.TcpTestSucceeded)"
Write-Output "### try GET with short timeout, fresh session ###"
$sw=[Diagnostics.Stopwatch]::StartNew()
try { $x=Invoke-WebRequest -Uri "http://$modemIp/" -UseBasicParsing -TimeoutSec 25; $sw.Stop(); Write-Output "GET / status=$($x.StatusCode) len=$($x.Content.Length) time=$($sw.ElapsedMilliseconds)ms" }
catch { $sw.Stop(); Write-Output "GET / FAILED after $($sw.ElapsedMilliseconds)ms" }
