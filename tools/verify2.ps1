$ErrorActionPreference='SilentlyContinue'
Write-Output "=== SSH/host alive ==="
hostname
Write-Output "=== mgmt path ==="
(Get-NetAdapter -Name 'Wi-Fi','Tailscale' | Select Name,Status | Format-Table -AutoSize | Out-String).Trim()
Write-Output "=== vSwitch + vNIC VLAN state ==="
(Get-VMSwitch | Select Name,SwitchType | Format-Table -AutoSize | Out-String).Trim()
(Get-VMNetworkAdapter -ManagementOS | Select Name,SwitchName,MacAddress | Format-Table -AutoSize | Out-String).Trim()
(Get-VMNetworkAdapterVlan -ManagementOS | Select VMNetworkAdapterName,OperationMode,AccessVlanId | Format-Table -AutoSize | Out-String).Trim()
Write-Output "=== Broadband Connection uses which device? ==="
$pb="C:\ProgramData\Microsoft\Network\Connections\Pbk\rasphone.pbk"
(Select-String -Path $pb -Pattern 'Device=|DEVICE=' | ForEach-Object {$_.Line}) -join "`n"
