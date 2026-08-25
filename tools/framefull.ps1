$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
function TryGet($s,$p){ try { return Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 15 } catch { return $null } }
$s=$null
for($i=1;$i -le 4;$i++){ try{
  $s=$null
  Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 15 | Out-Null
  $cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 12).Content.Trim() -replace '[^0-9A-Fa-f]',''
  if(-not $cnt){ Start-Sleep 3; continue }
  $s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
  $pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
  $body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
  $lr=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 15 -MaximumRedirection 3
  if($lr.StatusCode -eq 200){ break }
} catch { Start-Sleep 3 } }
$f = TryGet $s "/frame.asp"
Write-Output "=== ALL .asp paths anywhere in frame.asp ==="
$paths=[regex]::Matches($f.Content,'([A-Za-z0-9_\-/]+\.asp)') | ForEach-Object{$_.Groups[1].Value}
$paths | Sort-Object -Unique
Write-Output "=== menu labels (frameMen*/addMenu/text) ==="
$labels=[regex]::Matches($f.Content,'(?:addMenuItem|MenuItem|menuName|frameMenu)\s*\(?\s*["'']([^"'']+)["'']') | ForEach-Object{$_.Groups[1].Value}
$labels | Select-Object -First 40
Write-Output "=== DONE ==="
