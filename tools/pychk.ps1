$ErrorActionPreference='SilentlyContinue'
Write-Output "### python? ###"
$py = Get-Command python -ErrorAction SilentlyContinue
if ($py) { & python --version 2>&1 } else { Write-Output "no python" }
$py3 = Get-Command python3 -ErrorAction SilentlyContinue
if ($py3) { & python3 --version 2>&1 }
Write-Output "### scapy? ###"
& python -c "import scapy; print('scapy', scapy.__version__)" 2>&1
Write-Output "### npcap sdk / winpcap present? ###"
Test-Path "C:\Windows\System32\Npcap\wpcap.dll"
Test-Path "C:\Windows\System32\wpcap.dll"
