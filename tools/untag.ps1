. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged
Start-Sleep 3
Write-Output "### VLAN mode now ###"
(Get-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' | Select-Object OperationMode,AccessVlanId | Format-List | Out-String).Trim()
Start-Sleep 2
Write-Output "### HTTP GET / after untag ###"
$sw=[Diagnostics.Stopwatch]::StartNew()
try { $x=Invoke-WebRequest -Uri "http://$modemIp/" -UseBasicParsing -TimeoutSec 12; $sw.Stop(); Write-Output "GET / status=$($x.StatusCode) len=$($x.Content.Length) time=$($sw.ElapsedMilliseconds)ms" }
catch { $sw.Stop(); Write-Output "GET / FAILED after $($sw.ElapsedMilliseconds)ms" }
