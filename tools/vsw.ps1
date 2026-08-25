$ErrorActionPreference='SilentlyContinue'
Write-Output "### Existing VM Switches ###"
(Get-VMSwitch | Select-Object Name,SwitchType,NetAdapterInterfaceDescription | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### Existing Hyper-V vNIC (host) adapters ###"
(Get-VMNetworkAdapter -ManagementOS | Select-Object Name,SwitchName,MacAddress | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### All net adapters (incl hidden/virtual) ###"
(Get-NetAdapter -IncludeHidden | Select-Object Name,InterfaceDescription,Status,ifIndex | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### Management path adapters currently UP (non-Ethernet) ###"
(Get-NetAdapter | Where-Object {$_.Status -eq 'Up'} | Select-Object Name,InterfaceDescription,LinkSpeed | Format-Table -AutoSize | Out-String).Trim()
