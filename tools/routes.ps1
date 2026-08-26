. "$PSScriptRoot\fvconfig.ps1"
$modemIp = Get-FvModemIp
$ErrorActionPreference='SilentlyContinue'
Write-Output "### All IPv4 interfaces with IPs ###"
(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -notlike '127.*'} | Select-Object IPAddress,PrefixLength,InterfaceAlias | Sort-Object InterfaceAlias | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### Route to $modemIp ###"
(Find-NetRoute -RemoteIPAddress $modemIp | Select-Object IPAddress,InterfaceAlias,NextHop | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### 172.18.x interfaces (Docker/WSL?) ###"
(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -like '172.*'} | Select-Object IPAddress,InterfaceAlias | Format-Table -AutoSize | Out-String).Trim()
