[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
Write-Output "### تایید RegVlanid فعلی ###"
Get-NetAdapterAdvancedProperty -Name 'Ethernet' -RegistryKeyword 'RegVlanid' | Select-Object DisplayValue,RegistryValue | Format-List
Write-Output "### restart آداپتر برای اعمال قطعی VLAN ###"
Restart-NetAdapter -Name 'Ethernet' -Confirm:$false
Start-Sleep -Seconds 6
Write-Output "### وضعیت بعد از restart ###"
Get-NetAdapter -Name 'Ethernet' | Select-Object Name,Status,LinkSpeed | Format-List
Write-Output "### IP بعد از restart ###"
Get-NetIPAddress -InterfaceAlias 'Ethernet' -AddressFamily IPv4 | Select-Object IPAddress,PrefixLength | Format-List
Write-Output "### مسیر مدیریت (Tailscale/Wi-Fi) هنوز سالم است؟ ###"
Get-NetAdapter -Name 'Wi-Fi','Tailscale' | Select-Object Name,Status | Format-Table -Auto
