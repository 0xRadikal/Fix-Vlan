$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
Write-Output "### dumpcap interfaces ###"
& $dc -D 2>$null
Write-Output "### Map: NetAdapter name -> GUID ###"
Get-NetAdapter -IncludeHidden | Where-Object {$_.Name -match 'vEthernet|Ethernet'} | ForEach-Object {
  "{0}  =>  {1}  [{2}]" -f $_.Name, $_.InterfaceGuid, $_.Status
}
