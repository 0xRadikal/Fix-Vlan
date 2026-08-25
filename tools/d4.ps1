[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
$s=$null
$null=Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 10
$cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
$pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
$null=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body "UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt" -WebSession $s -UseBasicParsing -TimeoutSec 10
$fr=(Invoke-WebRequest -Uri "$base/frame.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content
Write-Output "frame.asp len=$($fr.Length)"
Write-Output "### همه لینک‌های منو (.asp) در frame.asp ###"
($fr | Select-String -Pattern "[\w/]+\.asp" -AllMatches).Matches.Value | Sort-Object -Unique
