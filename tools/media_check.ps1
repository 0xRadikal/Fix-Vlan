. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
$v=827
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Access -VlanId $v | Out-Null
Write-Output "set VLAN 827; polling media state of vEthernet (PPPoE-VLAN827)..."
for($i=0;$i -lt 10;$i++){
  $a = Get-NetAdapter -Name 'vEthernet (PPPoE-VLAN827)'
  Write-Output ("t+"+($i)+"s Status="+$a.Status+" MediaConnState="+$a.MediaConnectionState+" ifOper="+$a.ifOperStatus)
  Start-Sleep 1
}
# also check the physical Ethernet + does modem still ping while tagged?
$a2 = Get-NetAdapter -Name 'Ethernet'
Write-Output ("Physical Ethernet Status="+$a2.Status+" Media="+$a2.MediaConnectionState)
$png = Test-Connection $modemIp -Count 1 -Quiet
Write-Output ("ping modem while VLAN827 tagged = "+$png)
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged | Out-Null
Write-Output "restored untagged"
