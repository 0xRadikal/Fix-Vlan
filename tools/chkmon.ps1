$ErrorActionPreference='SilentlyContinue'
Write-Output "===== MonTrunk bindings ====="
Get-NetAdapterBinding -Name 'vEthernet (MonTrunk)' -IncludeHidden | Format-Table -AutoSize ComponentID,DisplayName,Enabled

Write-Output "===== PPPoE-VLAN827 bindings ====="
Get-NetAdapterBinding -Name 'vEthernet (PPPoE-VLAN827)' -IncludeHidden | Format-Table -AutoSize ComponentID,DisplayName,Enabled
