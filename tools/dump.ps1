. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$base="http://$modemIp"
$s=$null
$null=Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 10
$cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/",$modemIp)))
$pw=Get-FvModemPasswordB64
$null=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body "UserName=$(Get-FvModemUser)&PassWord=$pw&x.X_HW_Token=$cnt" -WebSession $s -UseBasicParsing -TimeoutSec 10

function Grab($p){ (Invoke-WebRequest -Uri "$base/$p" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content }

Write-Output "========== OPTIC INFO =========="
$o = Grab "html/amp/opticinfo/opticinfo.asp"
# استخراج مقادیر var
($o | Select-String -Pattern "var\s+\w+\s*=\s*[`"'][^`"']*[`"']|Rx\w*Power|Tx\w*Power|Voltage|Temperature|BiasCurrent" -AllMatches).Matches.Value | Select-Object -First 30

Write-Output "========== DEVICE INFO =========="
$d = Grab "html/ssmp/deviceinfo/deviceinfocut.asp"
($d | Select-String -Pattern "var\s+\w+\s*=\s*[`"'][^`"']*[`"']" -AllMatches).Matches.Value | Select-Object -First 25

Write-Output "========== ETH INFO =========="
$e = Grab "html/amp/ethinfo/ethinfo_cut.asp"
($e | Select-String -Pattern "var\s+\w+\s*=\s*[`"'][^`"']*[`"']|LinkStatus|Duplex|Speed" -AllMatches).Matches.Value | Select-Object -First 20
