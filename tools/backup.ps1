$ErrorActionPreference='SilentlyContinue'
$bk="C:\Windows\Temp\netbackup"
New-Item -ItemType Directory -Path $bk -Force | Out-Null
# Save current IP config of Ethernet
Get-NetIPConfiguration -InterfaceAlias Ethernet | Out-File "$bk\ipconfig_ethernet.txt"
Get-NetAdapter -IncludeHidden | Select-Object Name,InterfaceDescription,Status,MacAddress,ifIndex | Export-Csv "$bk\adapters.csv" -NoTypeInformation
Get-VMSwitch | Select-Object * | Export-Clixml "$bk\vmswitch.xml"
# record RegVlanid so we can revert
Get-NetAdapterAdvancedProperty -Name Ethernet | Select-Object DisplayName,RegistryKeyword,RegistryValue | Export-Csv "$bk\adv_props.csv" -NoTypeInformation
Write-Output "Backup saved to $bk"
Get-ChildItem $bk | Select-Object Name,Length | Format-Table -AutoSize | Out-String
