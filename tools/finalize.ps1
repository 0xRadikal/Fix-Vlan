. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
# 1) stable state: main vNIC untagged (modem panel reachable), MonTrunk enabled, no active dial
rasdial "Broadband Connection" /disconnect | Out-Null
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged | Out-Null
Enable-NetAdapter -Name 'vEthernet (MonTrunk)' -Confirm:$false | Out-Null
Start-Sleep 3

Write-Output "===== FINAL STATE ====="
Get-VMSwitch | Where-Object {$_.SwitchType -eq 'External'} | Format-Table -AutoSize Name,SwitchType,NetAdapterInterfaceDescription,AllowManagementOS
Get-VMNetworkAdapterVlan -ManagementOS | Where-Object {$_.ParentAdapter -like '*PPPoE-VLAN827*' -or $_.ParentAdapter -like '*MonTrunk*'} | Format-Table -AutoSize ParentAdapter,OperationMode,AccessVlanId

Write-Output "===== MODEM + MGMT REACHABILITY ====="
Write-Output ("ping modem $modemIp = " + (Test-Connection $modemIp -Count 2 -Quiet))
Write-Output ("Wi-Fi ip = " + ((Get-NetIPAddress -AddressFamily IPv4 -InterfaceAlias 'Wi-Fi').IPAddress))
Write-Output ("Tailscale ip = " + ((Get-NetIPAddress -AddressFamily IPv4 -InterfaceAlias 'Tailscale').IPAddress))

# 2) leave a ready-to-run "go live" script for when ISP provisions the service
$golive = @'
# Run this AFTER the ISP confirms they provisioned the PPPoE service-port for ONT SN <REDACTED_SN> on VLAN 827.
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName "PPPoE-VLAN827" -Access -VlanId 827
Start-Sleep 3
$cr = Get-Content C:\Windows\Temp\pc.txt
rasdial "Broadband Connection" $cr[0] $cr[1]
'@
$golive | Set-Content C:\Windows\Temp\golive_vlan827.ps1
Write-Output "wrote C:\Windows\Temp\golive_vlan827.ps1"
Write-Output "DONE"
