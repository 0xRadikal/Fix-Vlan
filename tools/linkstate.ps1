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
$o = TryGet $s "/html/amp/opticinfo/opticinfo.asp"
# find GetLinkState function body
$fn=[regex]::Match($o.Content,'function\s+GetLinkState\s*\([^)]*\)\s*\{[\s\S]{0,400}?\}')
Write-Output "=== GetLinkState() body ==="
Write-Output $fn.Value
# find any variable holding link/pon state value
Write-Output "=== vars containing State/Status assignment ==="
$vs=[regex]::Matches($o.Content,'var\s+\w*(?:[Ss]tate|[Ss]tatus|[Ll]ink)\w*\s*=\s*[^;]{1,80};')
foreach($v in $vs | Select-Object -First 15){ Write-Output ("   > "+$v.Value.Trim()) }
Write-Output "=== DONE ==="
