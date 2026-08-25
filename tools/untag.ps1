$ErrorActionPreference='SilentlyContinue'
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged
Start-Sleep 3
Write-Output "### VLAN mode now ###"
(Get-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' | Select OperationMode,AccessVlanId | Format-List | Out-String).Trim()
Start-Sleep 2
Write-Output "### HTTP GET / after untag ###"
$sw=[Diagnostics.Stopwatch]::StartNew()
try { $x=Invoke-WebRequest -Uri "http://192.168.100.1/" -UseBasicParsing -TimeoutSec 12; $sw.Stop(); Write-Output "GET / status=$($x.StatusCode) len=$($x.Content.Length) time=$($sw.ElapsedMilliseconds)ms" }
catch { $sw.Stop(); Write-Output "GET / FAILED after $($sw.ElapsedMilliseconds)ms" }
