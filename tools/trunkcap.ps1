$ErrorActionPreference='SilentlyContinue'
# Add a SECOND management vNIC on the same switch, set to TRUNK so tags are visible to capture
$exists = Get-VMNetworkAdapter -ManagementOS -Name 'MonTrunk' -ErrorAction SilentlyContinue
if (-not $exists) {
  Add-VMNetworkAdapter -ManagementOS -Name 'MonTrunk' -SwitchName 'PPPoE-VLAN827' -ErrorAction Stop
  Start-Sleep 3
}
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'MonTrunk' -Trunk -AllowedVlanIdList '1-1000' -NativeVlanId 0 -ErrorAction Stop
Start-Sleep 2
Write-Output "### vNIC VLAN modes ###"
(Get-VMNetworkAdapterVlan -ManagementOS | Select-Object VMNetworkAdapterName,OperationMode,AccessVlanId,NativeVlanId | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### new adapter + GUID ###"
(Get-NetAdapter -IncludeHidden | Where-Object {$_.Name -match 'MonTrunk'} | Select-Object Name,InterfaceGuid,Status | Format-List | Out-String).Trim()
# make sure MonTrunk has no IP conflicting (leave it)
