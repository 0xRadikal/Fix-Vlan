[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='Stop'
try {
  Write-Output "### مقدار فعلی VLAN ID ###"
  (Get-NetAdapterAdvancedProperty -Name 'Ethernet' -RegistryKeyword 'RegVlanid' | Select-Object -Exp DisplayValue)
  Write-Output "### ست کردن VLAN ID = 827 ###"
  Set-NetAdapterAdvancedProperty -Name 'Ethernet' -RegistryKeyword 'RegVlanid' -RegistryValue '827'
  Start-Sleep -Seconds 3
  Write-Output "### مقدار جدید ###"
  (Get-NetAdapterAdvancedProperty -Name 'Ethernet' -RegistryKeyword 'RegVlanid' | Select-Object -Exp DisplayValue)
  Write-Output "### وضعیت آداپتر بعد از تغییر ###"
  (Get-NetAdapter -Name 'Ethernet' | Select-Object -Exp Status)
} catch {
  Write-Output ("ERR: " + $_.Exception.Message)
}
