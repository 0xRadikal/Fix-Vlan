$ErrorActionPreference='Continue'
Write-Output "### STEP 0: revert RegVlanid to 0 (it doesn't tag anyway) ###"
Set-NetAdapterAdvancedProperty -Name 'Ethernet' -RegistryKeyword 'RegVlanid' -RegistryValue '0' -ErrorAction SilentlyContinue
Write-Output "RegVlanid now: $((Get-NetAdapterAdvancedProperty -Name Ethernet -RegistryKeyword RegVlanid).RegistryValue)"

Write-Output "### STEP 1: create External vSwitch bound to Realtek (AllowManagementOS=true) ###"
$existing = Get-VMSwitch -Name 'PPPoE-VLAN827' -ErrorAction SilentlyContinue
if ($existing) { Write-Output "Switch already exists, skipping create" }
else {
  New-VMSwitch -Name 'PPPoE-VLAN827' -NetAdapterName 'Ethernet' -AllowManagementOS $true -ErrorAction Stop | Out-Null
  Write-Output "vSwitch created"
}
Start-Sleep -Seconds 4
Write-Output "### STEP 2: set VLAN 827 (Access mode) on the host vNIC ###"
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId 827 -ErrorAction Stop
Start-Sleep -Seconds 2
Write-Output "### VERIFY ###"
(Get-VMNetworkAdapterVlan -ManagementOS | Select-Object VMNetworkAdapterName,OperationMode,AccessVlanId | Format-Table -AutoSize | Out-String).Trim()
(Get-NetAdapter | Where-Object {$_.Name -match 'vEthernet'} | Select-Object Name,Status,MacAddress | Format-Table -AutoSize | Out-String).Trim()
