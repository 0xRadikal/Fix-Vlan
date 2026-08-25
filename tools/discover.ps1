. C:\Windows\Temp\hwlib.ps1
HW-Connect | Out-Null
$idx = HW-Get "/index.asp"
Write-Output "### frames/menu در index.asp ###"
($idx | Select-String -Pattern '\w+\.asp' -AllMatches).Matches.Value | Sort-Object -Unique
