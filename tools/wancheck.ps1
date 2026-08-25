[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$base="http://192.168.100.1"
$s=$null
$null=Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 10
$cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
$pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
$null=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body "UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt" -WebSession $s -UseBasicParsing -TimeoutSec 10
function Grab($p){ try{(Invoke-WebRequest -Uri "$base/$p" -WebSession $s -UseBasicParsing -TimeoutSec 8).Content}catch{"ERR:$($_.Exception.Message)"} }

# تست وجود صفحات WAN/Service شناخته‌شده Huawei ONT
$wanpages = @(
 'html/bbsp/wan/wan.asp',
 'html/bbsp/wancfg/wancfg.asp',
 'html/network/wancfg.asp',
 'html/amp/wan/wancfg.asp',
 'html/bbsp/common/wan.asp',
 'html/ntwk/wan/wan.asp',
 'html/bbsp/wancfg/wanservicecfg.asp',
 'wancfg.asp',
 'html/bbsp/lancfg/lancfg.asp',
 'html/ssmp/servicecfg/servicecfg.asp'
)
Write-Output "### تست صفحات WAN ###"
foreach($p in $wanpages){
  $c=Grab $p
  $len=if($c -like 'ERR:*'){$c}else{$c.Length}
  $isWan = if($c -notlike 'ERR:*' -and ($c -match 'PPPoE|VLAN|WANMode|ServiceList|ConnType|IPMode')){'HAS_WAN_CONTENT'}else{''}
  Write-Output "  $p -> $len  $isWan"
}
