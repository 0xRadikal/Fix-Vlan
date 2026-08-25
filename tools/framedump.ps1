$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
$s=$null
Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 20 | Out-Null
$cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 15).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
$pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
$body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 20 -MaximumRedirection 3 | Out-Null
$r = Invoke-WebRequest -Uri "$base/frame.asp" -WebSession $s -UseBasicParsing -TimeoutSec 12
Write-Output "### frame.asp menu items (text + targets) ###"
$items = [regex]::Matches($r.Content,'(?i)(menuurl|url|href)\s*[:=]\s*["'']([^"'']+)["'']') | ForEach-Object {$_.Groups[2].Value}
$items | Sort-Object -Unique | Select-Object -First 60
Write-Output "### any InfoDisplay/menuInfo arrays ###"
$blocks = [regex]::Matches($r.Content,'(?i)(html/[A-Za-z0-9_/]+\.asp)') | ForEach-Object {$_.Groups[1].Value}
$blocks | Sort-Object -Unique | Select-Object -First 60
