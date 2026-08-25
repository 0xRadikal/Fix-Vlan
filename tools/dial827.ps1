$ErrorActionPreference='SilentlyContinue'
rasdial "Broadband Connection" /disconnect | Out-Null
Start-Sleep -Seconds 1
$cr = Get-Content C:\Windows\Temp\pc.txt
Write-Output "### DIAL over VLAN-827 vSwitch ###"
$dial = rasdial "Broadband Connection" $cr[0] $cr[1] 2>&1
Write-Output ($dial -join "`n")
Write-Output "### rasdial status ###"
rasdial 2>&1 | Out-String
