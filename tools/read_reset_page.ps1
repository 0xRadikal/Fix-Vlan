$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
$s=$null
$null = Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 12
$cnt = (Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
$pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
$body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
$null = Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 3
$global:S=$s
$reset = (Invoke-WebRequest -Uri "$base/html/ssmp/reset/reset.asp" -WebSession $s -UseBasicParsing -TimeoutSec 12).Content
Write-Output "===== reset.asp : forms / actions / cgi / reboot tokens ====="
($reset -split "`n") | Where-Object { $_ -match 'form|action=|\.cgi|Reboot|reboot|restart|Restart|RestoreDefault|Default|onclick|submit|function ' } | ForEach-Object { $_.Trim() } | Select-Object -First 50
