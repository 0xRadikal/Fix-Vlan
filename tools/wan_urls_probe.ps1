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
  Write-Output "login ok"
} catch { Write-Output ("LOGIN ERR: "+$_.Exception.Message) }
function G($p){ try { $r=Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 10; return @($r.StatusCode,$r.Content.Length) } catch { return @(($_.Exception.Response.StatusCode.value__),0) } }

# Standard Huawei ONT WAN/PPPoE/VLAN config page paths (across HG8xxx firmwares)
$cands = @(
 "/html/bbsp/wan/wan.asp",
 "/html/bbsp/wan/wancfg.asp",
 "/html/bbsp/wan/wancut.asp",
 "/html/bbsp/network/wan.asp",
 "/html/amp/wan/wan.asp",
 "/html/bbsp/wancfg/wancfg.asp",
 "/html/bbsp/wancfg/wandetail.asp",
 "/html/network/wan/wan.asp",
 "/html/ssmp/wan/wan.asp",
 "/html/bbsp/pppoe/pppoe.asp",
 "/html/bbsp/broadband/broadband.asp",
 "/html/amp/vlan/vlan.asp",
 "/html/bbsp/vlan/vlan.asp",
 "/html/bbsp/lan/lan.asp",
 "/html/amp/lanport/lanport.asp",
 "/html/bbsp/wan/internetcfg.asp",
 "/html/bbsp/netconf/netconf.asp",
 "/html/amp/mode/mode.asp",
 "/html/bbsp/wan/servicecfg.asp",
 "/html/bbsp/wlan/wlanbasic.asp",
 "/html/bbsp/route/route.asp",
 "/wancfg.asp",
 "/html/status/wan.asp"
)
$found = @()
foreach($p in $cands){
  $r = G $p
  $tag = if($r[0] -eq 200 -and $r[1] -gt 200){ "*** EXISTS ***" } elseif($r[0] -eq 200){ "(200 but tiny)" } else { "" }
  Write-Output ("{0,-45} http={1,-4} len={2} {3}" -f $p,$r[0],$r[1],$tag)
  if($r[0] -eq 200 -and $r[1] -gt 200){ $found += $p }
}
Write-Output ("FOUND_WAN_PAGES: " + ($found -join ', '))
