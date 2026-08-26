. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$base="http://$modemIp"
$s=$null
# the response body is not needed; this call exists only to create $s (the session)
$null=Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 10
$cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/",$modemIp)))
$pw=Get-FvModemPasswordB64
$lr=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body "UserName=$(Get-FvModemUser)&PassWord=$pw&x.X_HW_Token=$cnt" -WebSession $s -UseBasicParsing -TimeoutSec 10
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
($idx | Select-String -Pattern '(?i)(src|href)\s*=\s*["''][^"'']+' -AllMatches).Matches.Value | Sort-Object -Unique | Select-Object -First 25
