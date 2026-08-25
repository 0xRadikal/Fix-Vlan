$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
function TryGet($s,$p){ try { return Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 12 } catch { return $null } }
$s=$null
for($i=1;$i -le 5;$i++){ try{
  $s=$null
  Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 12 | Out-Null
  $cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content.Trim() -replace '[^0-9A-Fa-f]',''
  if(-not $cnt){ Start-Sleep 3; continue }
  $s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
  $pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
  $body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
  $lr=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 3
  if($lr.StatusCode -eq 200){ Write-Output "login OK (try $i)"; break }
} catch { Start-Sleep 3 } }
if(-not $s){ Write-Output "LOGIN FAILED - modem web unstable"; exit }
# Read frame.asp (the menu) fully to see ALL real available pages/tabs
$f = TryGet $s "/frame.asp"
if($f){
  Write-Output "=== frame.asp length: $($f.Content.Length) ==="
  Write-Output "=== all .asp/.htm references ==="
  ([regex]::Matches($f.Content,'([A-Za-z0-9_\-]+/)*[A-Za-z0-9_\-]+\.(?:asp|htm|html)') | ForEach-Object{$_.Value} | Sort-Object -Unique) -join "`n"
  Write-Output "=== menu text labels (any readable words near frame) ==="
  ([regex]::Matches($f.Content,'InitValue\s*=\s*["'']([^"'']+)["'']') | ForEach-Object{$_.Groups[1].Value} | Select-Object -First 40) -join "`n"
}
