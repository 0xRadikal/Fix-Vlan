. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$base="http://$modemIp"
function HW-Try($u,$p){
  $s=$null
  $null=Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 8
  $cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content.Trim() -replace '[^0-9A-Fa-f]',''
  $s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/",$modemIp)))
  $pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($p))
  $body="UserName=$u&PassWord=$pw&x.X_HW_Token=$cnt"
  $resp=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 10 -MaximumRedirection 3
  Write-Output "=== user=$u respLen=$($resp.Content.Length) ==="
  $flat = ($resp.Content -replace "[`r`n]+"," ")
  Write-Output $flat.Substring(0,[Math]::Min(430,$flat.Length))
  Write-Output "--- now fetch index.asp with same session ---"
  $idx=Invoke-WebRequest -Uri "$base/index.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8
  Write-Output "index.asp len=$($idx.Content.Length) hasLogin=$($idx.Content -match 'txt_Password')"
}
HW-Try (Get-FvModemUser) (Get-FvModemPassword)
