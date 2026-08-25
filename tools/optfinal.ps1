$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
$s=$null
Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 20 | Out-Null
$cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 15).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
$pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
$body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 20 -MaximumRedirection 3 | Out-Null
$try = @(
 '/html/ssmp/optic/opticinfo.asp','/html/ssmp/optic/optic.asp','/html/ssmp/deviceinfo/deviceinfo.asp',
 '/html/ssmp/pon/ponstatus.asp','/html/ssmp/status/status.asp','/html/ssmp/wan/wan.asp',
 '/html/amp/gpononustate/gpononustate.asp','/html/ssmp/gpon/gpon.asp','/html/ssmp/ethstat/ethstat.asp',
 '/html/ssmp/opticinfo/opticinfo.asp'
)
foreach ($p in $try) {
  $r = Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 12
  Write-Output ("[{0}] {1} len={2}" -f $p,$r.StatusCode,$r.Content.Length)
  if ($r.StatusCode -eq 200 -and $r.Content.Length -gt 400) {
    $vals = [regex]::Matches($r.Content,'(?i)(RxPower|TxPower|Temperature|Voltage|BiasCurrent|OpticalState|OnuState|LineState|LinkStat|RegisterState|CurrRxPower|CurrTxPower)[^=:]*[=:]\s*["'']?([\-0-9\.A-Za-z]+)')
    foreach ($v in $vals) { Write-Output ("   {0} = {1}" -f $v.Groups[1].Value,$v.Groups[2].Value) }
  }
}
