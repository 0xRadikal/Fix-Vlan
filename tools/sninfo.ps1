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
# try device info pages with different path conventions
$pages=@('/html/amp/deviceinfo/deviceinfo.asp','/html/network/deviceinfo.asp','/html/amp/devinfo/devinfo.asp','/html/ssmp/devinfo/devinfo.asp','/html/bbsp/deviceinfo/deviceinfo.asp','/html/amp/deviceinfo/devinfo.asp')
foreach($p in $pages){
  $r=TryGet $s $p
  if($r -and $r.StatusCode -eq 200 -and $r.Content.Length -gt 150){
    Write-Output ("HIT [{0}] len={1}" -f $p,$r.Content.Length)
    $ms=[regex]::Matches($r.Content,'[^\r\n<>;]*(?:SN|Serial|Version|Model|HWVer|SWVer|Equip|Product)[^\r\n<>;]*')
    foreach($m in $ms | Select-Object -First 12){ $t=$m.Value.Trim(); if($t.Length -gt 3){ Write-Output ("   > "+$t) } }
  }
}
Write-Output "=== DONE ==="
