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
# dump left menu / index for all page hrefs
$m = TryGet $s "/index.asp"
Write-Output "=== all hrefs/InitValue pages in index.asp ==="
$hs=[regex]::Matches($m.Content,'(?:MenuUrl|InitValue|href|src)\s*[=:]\s*["'']([^"'']+\.(?:asp|htm|html))["'']') | ForEach-Object{$_.Groups[1].Value}
$hs | Sort-Object -Unique
# Also fetch the opticinfo page and print PON/register related tokens
$o = TryGet $s "/html/amp/opticinfo/opticinfo.asp"
Write-Output "=== opticinfo: raw stOpticInfo + any State/GPON tokens ==="
$toks=[regex]::Matches($o.Content,'[^\r\n<>;]*(?:stOpticInfo\(|OnuState|GponState|RegState|PONIdentifier|BudgetClass|LinkState)[^\r\n<>;]*')
foreach($t in $toks | Select-Object -First 15){ Write-Output ("   > "+$t.Value.Trim()) }
Write-Output "=== DONE ==="
