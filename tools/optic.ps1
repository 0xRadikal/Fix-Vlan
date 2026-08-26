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
$o=(Invoke-WebRequest -Uri "$base/html/amp/opticinfo/opticinfo.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content
Write-Output "### همه var های opticinfo (وضعیت واقعی) ###"
($o | Select-String -Pattern "var\s+\w+\s*=\s*'[^']*'" -AllMatches).Matches.Value
Write-Output "### مقادیر جدول (RxPower/TxPower/Temp/Voltage واقعی) ###"
($o | Select-String -Pattern "InfoValue\.\w+\s*=\s*[^;]+|-?\d+\.\d+\s*(dBm|V|mA|C)" -AllMatches).Matches.Value | Select-Object -First 20
