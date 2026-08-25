$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
$s=$null
try {
  $null = Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 12
  $cnt = (Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content.Trim() -replace '[^0-9A-Fa-f]',''
  $s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
  $pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
  $body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
  $null = Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 3
} catch { Write-Output ("LOGIN ERR: "+$_.Exception.Message) }
function G($p){ try { return (Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 15).Content } catch { return "" } }

$di = G "/html/ssmp/deviceinfo/deviceinfocut.asp"
Write-Output "===== DEVICE INFO CALLS ====="
[regex]::Matches($di, "new stDeviceInfo\(([^\)]*)\)") | ForEach-Object { Write-Output ("  " + $_.Groups[1].Value) }

$oi = G "/html/amp/opticinfo/opticinfo.asp"
Write-Output "===== OPTIC / LINK STATE ====="
[regex]::Matches($oi, "new stOpticInfo\(([^\)]*)\)") | ForEach-Object { Write-Output ("  optic: " + $_.Groups[1].Value) }
$mState = [regex]::Match($oi, "var State\s*=\s*([^;]+);")
if($mState.Success){ Write-Output ("  State = " + $mState.Groups[1].Value.Trim()) }
$mLT = [regex]::Match($oi, "LinkTime\s*=\s*'?([0-9]+)'?")
if($mLT.Success){ Write-Output ("  LinkTime(s) = " + $mLT.Groups[1].Value) }
