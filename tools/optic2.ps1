$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
# NOTE: modem is reachable via xray_tun route; try direct anyway
$s=$null
try {
  $null=Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 10
  $cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content.Trim() -replace '[^0-9A-Fa-f]',''
  $s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
  $pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
  $body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
  $null=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 10 -MaximumRedirection 3
  Write-Output "LOGIN OK"
  # fetch optic info page (common Huawei paths)
  foreach ($p in @('/html/amp/opticinfo/opticinfo.asp','/html/ssmp/opticinfo/opticinfo.asp','/html/amp/optic/opticinfo.asp')) {
    $r = Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 8
    if ($r.StatusCode -eq 200 -and $r.Content.Length -gt 200) {
      Write-Output "### PAGE $p (len $($r.Content.Length)) ###"
      # extract numbers near RxPower/TxPower/Voltage/Temp
      $m = [regex]::Matches($r.Content, '(RxPower|TxPower|Temperature|Voltage|BiasCurrent|OpticState|olt|Rx|Tx)\w*\s*=\s*"?([\-0-9\.]+)"?')
      foreach ($x in $m) { Write-Output ("{0} = {1}" -f $x.Groups[1].Value, $x.Groups[2].Value) }
      break
    }
  }
} catch { Write-Output "ERR: $($_.Exception.Message)" }
