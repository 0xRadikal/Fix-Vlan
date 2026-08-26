. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
Write-Output "### Ethernet (physical) now bound to vSwitch - IP should be gone ###"
(Get-NetIPAddress -InterfaceAlias 'Ethernet' -AddressFamily IPv4 | Select-Object IPAddress,PrefixLength | Format-List | Out-String).Trim()
Write-Output "### vEthernet (PPPoE-VLAN827) IP ###"
(Get-NetIPAddress -InterfaceAlias 'vEthernet (PPPoE-VLAN827)' -AddressFamily IPv4 | Select-Object IPAddress,PrefixLength | Format-List | Out-String).Trim()
Write-Output "### Can we still reach untagged modem $modemIp via VLAN-827 vNIC? (should be NO if tagging works) ###"
$p = Test-Connection -ComputerName $modemIp -Count 3 -Quiet
Write-Output "modem reachable = $p"
Write-Output "### mgmt path still alive? Wi-Fi + Tailscale ###"
(Get-NetAdapter -Name 'Wi-Fi','Tailscale' | Select-Object Name,Status | Format-Table -AutoSize | Out-String).Trim()
