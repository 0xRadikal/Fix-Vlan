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
function G($p){ try { $r=Invoke-WebRequest -Uri "$base$p" -WebSession $s -UseBasicParsing -TimeoutSec 12; return @($r.StatusCode,$r.Content) } catch { return @(($_.Exception.Response.StatusCode.value__),"") } }

Write-Output "===== MENU / FRAME enumeration (what the panel actually links to) ====="
foreach($mp in @("/index.asp","/frame.asp","/html/frame.asp","/menu.asp","/html/menu.asp")){
  $res = G $mp
  Write-Output ("MENU " + $mp + "  http=" + $res[0] + "  len=" + $res[1].Length)
  if($res[1].Length -gt 0){
    # pull all .asp references + menu labels
    [regex]::Matches($res[1], "[A-Za-z0-9_\/]+\.asp") | ForEach-Object { $_.Value } | Sort-Object -Unique | ForEach-Object { "   link: $_" }
  }
}
