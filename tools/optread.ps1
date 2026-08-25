$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
$s=$null
Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 20 | Out-Null
$cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 15).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
$pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
$body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
$lr=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 20 -MaximumRedirection 3
Write-Output "login http=$($lr.StatusCode)"
# enumerate frame menu to find real page paths
$fr = Invoke-WebRequest -Uri "$base/index.asp" -WebSession $s -UseBasicParsing -TimeoutSec 15
$paths = [regex]::Matches($fr.Content,'["'']([^"'']+\.asp)["'']') | ForEach-Object {$_.Groups[1].Value} | Sort-Object -Unique
Write-Output "### .asp paths referenced in index (optic/pon/status/eth) ###"
$paths | Where-Object {$_ -match 'optic|pon|status|eth|wan|info|device'} | Select-Object -First 40
