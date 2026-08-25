$ErrorActionPreference='SilentlyContinue'
Write-Output "### Windows edition/version ###"
(Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,OSArchitecture | Format-List | Out-String).Trim()
Write-Output "### Hyper-V feature state ###"
(Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All | Select-Object FeatureName,State | Format-List | Out-String).Trim()
Write-Output "### Hyper-V PowerShell module? ###"
if (Get-Command Get-VMSwitch -ErrorAction SilentlyContinue) { "Get-VMSwitch AVAILABLE" } else { "Get-VMSwitch NOT available" }
Write-Output "### NIC driver info ###"
(Get-NetAdapter -Name Ethernet | Select-Object InterfaceDescription,DriverProvider,DriverVersion,DriverFileName | Format-List | Out-String).Trim()
Write-Output "### All VLAN-related advanced properties on Ethernet ###"
(Get-NetAdapterAdvancedProperty -Name Ethernet | Where-Object {$_.DisplayName -match 'VLAN|Priority|Tag|QoS'} | Select-Object DisplayName,RegistryKeyword,RegistryValue,DisplayValue | Format-Table -AutoSize | Out-String).Trim()
