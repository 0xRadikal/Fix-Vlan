$ErrorActionPreference='SilentlyContinue'
Write-Output "### RegVlanid current value ###"
Get-NetAdapterAdvancedProperty -Name 'Ethernet' -RegistryKeyword 'RegVlanid' | Select-Object DisplayName,RegistryValue | Format-List
Write-Output "### IP config on Ethernet ###"
Get-NetIPAddress -InterfaceAlias 'Ethernet' -AddressFamily IPv4 | Select-Object IPAddress,PrefixLength | Format-List
Write-Output "### DEFINITIVE TEST: can we still reach untagged modem 192.168.100.1? ###"
$p = Test-Connection -ComputerName 192.168.100.1 -Count 3 -Quiet
if ($p) { Write-Output "REACHABLE=YES  -> RegVlanid is NOT tagging traffic (untagged modem still answers)" }
else { Write-Output "REACHABLE=NO   -> traffic likely tagged (untagged modem no longer answers)" }
