$ErrorActionPreference='SilentlyContinue'
Write-Output "### All IPv4 interfaces with IPs ###"
(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -notlike '127.*'} | Select IPAddress,PrefixLength,InterfaceAlias | Sort InterfaceAlias | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### Route to 192.168.100.1 ###"
(Find-NetRoute -RemoteIPAddress 192.168.100.1 | Select-Object IPAddress,InterfaceAlias,NextHop | Format-Table -AutoSize | Out-String).Trim()
Write-Output "### 172.18.x interfaces (Docker/WSL?) ###"
(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -like '172.*'} | Select IPAddress,InterfaceAlias | Format-Table -AutoSize | Out-String).Trim()
