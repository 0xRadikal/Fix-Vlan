. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
$base="http://$modemIp"
function TryGet($s,$p){ try { return Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 15 } catch { return $null } }
# robust login with retries
$s=$null
for($i=1;$i -le 4;$i++){
  try{
    $s=$null
    Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 15 | Out-Null
    $cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 12).Content.Trim() -replace '[^0-9A-Fa-f]',''
    if(-not $cnt){ Start-Sleep 3; continue }
    $s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/",$modemIp)))
    $pw=Get-FvModemPasswordB64
    $body="UserName=$(Get-FvModemUser)&PassWord=$pw&x.X_HW_Token=$cnt"
    $lr=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 15 -MaximumRedirection 3
    if($lr.StatusCode -eq 200){ Write-Output "login OK (try $i)"; break }
  } catch { Start-Sleep 3 }
}
# GET the WAP/menu structure and search whole site for optic asp
# fetched only to warm the session / confirm reachability; body unused here
$null = TryGet $s "/index.asp"
# Huawei ONT optic page is commonly under /html/... discover by fetching known candidates and dumping any numeric optical data
$cands = @(
 '/html/amp/opticinfo/opticinfo.asp','/html/network/opticinfo.asp','/html/ssmp/opticinfo/opticinfo.asp',
 '/html/bbsp/common/GetOpticInfo.asp','/html/amp/gpon/gponinfo.asp','/html/ssmp/deviceinfo/systeminfo.asp',
 '/html/bbsp/pon/poninfo.asp','/html/ssmp/wlanbasic/wlanbasic.asp','/html/amp/deviceinfo/deviceinfo.asp',
 '/html/ssmp/opticstate/opticstate.asp','/cgi-bin/optic.cgi'
)
foreach($p in $cands){
  $r = TryGet $s $p
  if($r -and $r.StatusCode -eq 200 -and $r.Content.Length -gt 100){
    Write-Output ("HIT [{0}] len={1}" -f $p,$r.Content.Length)
    if($r.Content -match 'Rx|Tx|Optic|Power|dBm|Register|OnuState|GPON'){
      # print any lines/tokens containing optical keywords
      $ms=[regex]::Matches($r.Content,'[^\r\n<>]*(?:Rx|Tx|Optic|Power|dBm|Register|OnuState|GPON|Temperature|Voltage)[^\r\n<>]*')
      foreach($m in $ms | Select-Object -First 20){ Write-Output ("   > "+$m.Value.Trim()) }
    }
  }
}
Write-Output "=== DONE ==="
