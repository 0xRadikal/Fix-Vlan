$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
function Login {
  $s=$null
  Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 20 | Out-Null
  $cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 15).Content.Trim() -replace '[^0-9A-Fa-f]',''
  $s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
  $pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
  $body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
  Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 20 -MaximumRedirection 3 | Out-Null
  return $s
}
$s = $null
for ($i=1; $i -le 3; $i++) { try { $s = Login; if ($s) { Write-Output "login $i OK"; break } } catch { Write-Output "attempt $i err"; Start-Sleep 2 } }
if (-not $s) { Write-Output "LOGIN FAILED"; exit }
$pages = @('/html/ssmp/opticinfo/opticinfo.asp','/html/amp/opticinfo/opticinfo.asp','/html/ssmp/deviceinfo/deviceinfo.asp','/html/ssmp/poninfo/poninfo.asp','/html/status/status.asp')
foreach ($p in $pages) {
  try {
    $r = Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 15
    Write-Output ("[{0}] status={1} len={2}" -f $p,$r.StatusCode,$r.Content.Length)
    if ($r.StatusCode -eq 200 -and $r.Content.Length -gt 200) {
      $vals = [regex]::Matches($r.Content,'(RxPower|TxPower|Temperature|Voltage|BiasCurrent|OpticalState|OnuState|LineState|LinkStatus)\s*[=:]\s*["'']?([^"''<;,\r\n]+)')
      foreach ($v in $vals) { Write-Output ("  {0} = {1}" -f $v.Groups[1].Value,$v.Groups[2].Value.Trim()) }
    }
  } catch { Write-Output ("[{0}] ERR" -f $p) }
}
