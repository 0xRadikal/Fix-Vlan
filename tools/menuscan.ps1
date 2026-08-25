$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
$s=$null
Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 20 | Out-Null
$cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 15).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
$pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
$body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 20 -MaximumRedirection 3 | Out-Null
# grab common Huawei menu/frame files
foreach ($f in @('/index.asp','/frame.asp','/menu.asp','/html/menu.asp','/top.asp')) {
  $r = Invoke-WebRequest -Uri "$base$f" -WebSession $s -UseBasicParsing -TimeoutSec 12
  if ($r.StatusCode -eq 200) {
    $u = [regex]::Matches($r.Content,'(?i)(?:href|src|url|location\.href)\s*=?\s*["'']?([A-Za-z0-9_/\.]+\.(?:asp|html|htm|cgi))') | ForEach-Object {$_.Groups[1].Value}
    if ($u) { Write-Output "### $f -> refs ###"; $u | Sort-Object -Unique | Select-Object -First 25 }
  }
}
