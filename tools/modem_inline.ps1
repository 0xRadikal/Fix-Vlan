$ErrorActionPreference='SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls
$base="http://192.168.100.1"
$s=$null
try {
  $null = Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 12
  $cnt = (Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content.Trim() -replace '[^0-9A-Fa-f]',''
  $s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
  $pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
  $body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
  $login = Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 3
  Write-Output ("login http=" + $login.StatusCode + " tokenLen=" + $cnt.Length)
} catch {
  Write-Output ("LOGIN ERR: " + $_.Exception.Message)
}

function G($p){ try { return (Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 15).Content } catch { return "" } }

$pages = @(
  "/html/ssmp/deviceinfo/deviceinfo.asp",
  "/html/ssmp/deviceinfo/deviceinfocut.asp",
  "/html/amp/opticinfo/opticinfo.asp"
)
foreach($p in $pages){
  $ct = G $p
  $len = 0; if($ct){ $len = $ct.Length }
  Write-Output ("PAGE " + $p + "  len=" + $len)
  if($len -gt 0){
    # print any line containing SN/optic tokens
    ($ct -split "`n") | Where-Object { $_ -match 'SN|erial|Optic|State|LinkTime|TxPower|RxPower|Model|Version|Vendor|Equip' } | ForEach-Object { "  >> " + $_.Trim() } | Select-Object -First 20
  }
}
