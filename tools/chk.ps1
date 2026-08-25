$ErrorActionPreference='SilentlyContinue'
Write-Output "### Ethernet (physical) now bound to vSwitch - IP should be gone ###"
(Get-NetIPAddress -InterfaceAlias 'Ethernet' -AddressFamily IPv4 | Select IPAddress,PrefixLength | Format-List | Out-String).Trim()
Write-Output "### vEthernet (PPPoE-VLAN827) IP ###"
(Get-NetIPAddress -InterfaceAlias 'vEthernet (PPPoE-VLAN827)' -AddressFamily IPv4 | Select IPAddress,PrefixLength | Format-List | Out-String).Trim()
Write-Output "### Can we still reach untagged modem 192.168.100.1 via VLAN-827 vNIC? (should be NO if tagging works) ###"
$p = Test-Connection -ComputerName 192.168.100.1 -Count 3 -Quiet
Write-Output "modem reachable = $p"
Write-Output "### mgmt path still alive? Wi-Fi + Tailscale ###"
(Get-NetAdapter -Name 'Wi-Fi','Tailscale' | Select Name,Status | Format-Table -AutoSize | Out-String).Trim()
