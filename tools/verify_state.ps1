. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
Write-Output "=== 1. hostname + mgmt path ==="
hostname
(Get-NetAdapter -Name 'Wi-Fi','Tailscale' -ErrorAction SilentlyContinue | Select-Object Name,Status | Format-Table -AutoSize | Out-String).Trim()
Write-Output "=== 2. vSwitch + vNIC VLAN state ==="
(Get-VMSwitch | Select-Object Name,SwitchType,NetAdapterInterfaceDescription | Format-Table -AutoSize | Out-String).Trim()
(Get-VMNetworkAdapterVlan -ManagementOS | Select-Object VMNetworkAdapterName,OperationMode,AccessVlanId,NativeVlanId | Format-Table -AutoSize | Out-String).Trim()
Write-Output "=== 3. IP on vEthernet-827 ==="
(Get-NetIPAddress -InterfaceAlias 'vEthernet (PPPoE-VLAN827)' -AddressFamily IPv4 | Select-Object IPAddress,PrefixLength | Format-List | Out-String).Trim()
Write-Output "=== 4. modem ping + http quick ==="
$p=Test-Connection $modemIp -Count 2 2>$null; "ping replies=$(($p|Measure-Object).Count)"
$t=Test-NetConnection $modemIp -Port 80 -WarningAction SilentlyContinue; "tcp80=$($t.TcpTestSucceeded)"
