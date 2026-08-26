. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
$base="http://$modemIp"
$s=$null
$null=Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 12
$cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/",$modemIp)))
$pw=Get-FvModemPasswordB64
$body="UserName=$(Get-FvModemUser)&PassWord=$pw&x.X_HW_Token=$cnt"
$lr=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 3
Write-Output "login status=$($lr.StatusCode)"
# get main menu to discover optic page link
$menu = Invoke-WebRequest -Uri "$base/index.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10
$links = [regex]::Matches($menu.Content,'(?i)(href|url)\s*=\s*["'']([^"'']*(?:optic|pon|wan|status|info)[^"'']*)["'']') | ForEach-Object {$_.Groups[2].Value} | Sort-Object -Unique
Write-Output "### candidate links ###"
$links | Select-Object -First 30
