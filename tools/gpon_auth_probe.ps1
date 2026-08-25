# READ-ONLY probe of GPON authentication configuration on HG8310M (telecomadmin).
# NO writes, NO changes. Pure GET. Goal: discover current SN / PLOAM / LOID / equipment-id
# and whether an auth-config page exists that we could (later, with user consent) modify.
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
} catch { Write-Output ("LOGIN ERR: " + $_.Exception.Message) }

function G($p){ try { return (Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 15) } catch { return $null } }

# Candidate GPON auth / equipment pages on Huawei EchoLife ONTs (varies by fw). Probe existence.
$pages = @(
  "/html/amp/gpgovlan/gpovlan.asp",
  "/html/amp/pon/pon.asp",
  "/html/amp/pon/ponauth.asp",
  "/html/amp/gponauth/gponauth.asp",
  "/html/ssmp/gponinfo/gponinfo.asp",
  "/html/ssmp/deviceinfo/deviceinfo.asp",
  "/html/amp/opticinfo/opticinfo.asp",
  "/html/network/gpon/gpon.asp",
  "/html/bbsp/wanpon/wanpon.asp",
  "/html/ssmp/loid/loid.asp",
  "/html/amp/loid/loid.asp",
  "/html/amp/sn/sn.asp",
  "/html/ssmp/sn/sn.asp",
  "/html/amp/equipment/equipment.asp"
)
Write-Output "===== PAGE EXISTENCE PROBE ====="
foreach($p in $pages){
  $r = G $p
  if($r){ Write-Output ("FOUND len=" + $r.Content.Length + "  " + $p) }
  else  { Write-Output ("----- (none)         " + $p) }
}

# Try the Huawei get.cgi telemetry for GPON/PLOAM/LOID objects (read-only)
Write-Output "===== get.cgi InternetGatewayDevice X_HW GPON objects (read-only) ====="
$objs = @(
  "InternetGatewayDevice.WANDevice.1.X_HW_GponInterfaceConfig",
  "InternetGatewayDevice.X_HW_DEBUG.PON",
  "InternetGatewayDevice.WANDevice.1.X_HW_GponInterfaceConfig.Password",
  "InternetGatewayDevice.WANDevice.1.X_HW_GponInterfaceConfig.LOID",
  "InternetGatewayDevice.WANDevice.1.X_HW_GponInterfaceConfig.LOIDPassword"
)
foreach($o in $objs){
  $r = G ("/get.cgi?x=" + $o)
  $len=0; if($r){$len=$r.Content.Length}
  Write-Output ("GET " + $o + "  http=" + ($(if($r){$r.StatusCode}else{'ERR'})) + " len=" + $len)
  if($r -and $len -gt 0 -and $len -lt 2000){ Write-Output ("   >> " + ($r.Content -replace '\s+',' ').Trim()) }
}
Write-Output "===== DONE ====="
