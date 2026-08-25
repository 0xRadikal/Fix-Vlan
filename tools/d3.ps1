[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
$s=$null
$r0=Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 10
$cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
$pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
$lr=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body "UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt" -WebSession $s -UseBasicParsing -TimeoutSec 10
Write-Output "login resp len=$($lr.Content.Length)"
Write-Output "cookies after login:"
$s.Cookies.GetCookies($base) | ForEach-Object { "  $($_.Name)=$($_.Value.Substring(0,[Math]::Min(20,$_.Value.Length)))..." }
# حالا بلافاصله index و صفحات مهم
foreach($p in @('/index.asp','/html/amp/wan/wan.asp','/html/network/wan.asp','/html/amp/wanpppoe/wanpppoe.asp')){
  $c=Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 8
  Write-Output "GET $p -> status=$($c.StatusCode) len=$($c.Content.Length)"
}
# استخراج frame های index
$idx=(Invoke-WebRequest -Uri "$base/index.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content
Write-Output "### index frames ###"
($idx | Select-String -Pattern '(?i)(src|href)\s*=\s*["''][^"'']+' -AllMatches).Matches.Value | Sort-Object -Unique | Select -First 25
