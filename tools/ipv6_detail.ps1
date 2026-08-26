. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='SilentlyContinue'
$ts=(Get-FvTshark)
$pm="C:\Windows\Temp\passive.pcapng"

# restore modem reachability first
Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName 'PPPoE-VLAN827' -Untagged | Out-Null

Write-Output "===== IPv6 src + icmpv6 type ====="
& $ts -r $pm -Y "icmpv6" -T fields -e frame.number -e ipv6.src -e ipv6.dst -e icmpv6.type 2>$null
Write-Output ""
Write-Output "===== icmpv6 types present ====="
& $ts -r $pm -Y "icmpv6" -T fields -e icmpv6.type 2>$null | Sort-Object -Unique
Write-Output ""
Write-Output "===== First packet full detail ====="
& $ts -r $pm -c 1 -V 2>$null | Select-String -Pattern 'Source:|Destination:|Type|Next Header|Hop|Router|Prefix|MTU|Lifetime|Target' | ForEach-Object {$_.Line.Trim()} | Select-Object -First 25
