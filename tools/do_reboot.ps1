$ErrorActionPreference='SilentlyContinue'
# ensure untagged so panel reachable after boot
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged | Out-Null
Start-Sleep 2
$base="http://192.168.100.1"
$s=$null
$null = Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 12
$cnt = (Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content.Trim() -replace '[^0-9A-Fa-f]',''
$s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
$pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
$body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
$null = Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 3

# fetch a fresh token for the set.cgi call
$tok = (Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content.Trim() -replace '[^0-9A-Fa-f]',''
Write-Output ("reboot token len=" + $tok.Length)
$rbUri = "$base/set.cgi?x=InternetGatewayDevice.X_HW_DEBUG.SMP.DM.ResetBoard&RequestFile=html/ssmp/reset/reset.asp"
$rbBody = "x.X_HW_Token=$tok"
try {
  $r = Invoke-WebRequest -Uri $rbUri -Method POST -Body $rbBody -WebSession $s -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 2
  Write-Output ("reboot POST http=" + $r.StatusCode)
} catch {
  Write-Output ("reboot POST resp: " + $_.Exception.Message)
}
Write-Output "REBOOT_ISSUED"
