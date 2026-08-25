# کتابخانه login مودم Huawei — session را در $global:HWS نگه می‌دارد
. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$global:base="http://$modemIp"
function HW-Connect {
  $s=$null
  $null=Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 10
  $cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content.Trim() -replace '[^0-9A-Fa-f]',''
  $s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/",$modemIp)))
  $pw=Get-FvModemPasswordB64
  $body="UserName=$(Get-FvModemUser)&PassWord=$pw&x.X_HW_Token=$cnt"
  $null=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 10 -MaximumRedirection 3
  $global:HWS=$s
  return $s
}
function HW-Get($path){
  return (Invoke-WebRequest -Uri "$base$path" -WebSession $global:HWS -UseBasicParsing -TimeoutSec 12).Content
}
