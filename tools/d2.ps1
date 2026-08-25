. C:\Windows\Temp\hwlib.ps1
HW-Connect | Out-Null
$idx = HW-Get "/index.asp"
Write-Output "### طول index: $($idx.Length) ###"
Write-Output "### src/frame ها ###"
($idx | Select-String -Pattern 'src\s*=\s*["''][^"'']+["'']|frame|iframe' -AllMatches).Matches.Value | Sort-Object -Unique | Select-Object -First 20
Write-Output "### همه لینک‌های .asp و .html ###"
($idx | Select-String -Pattern '[\w/]+\.(asp|html|htm|cgi)' -AllMatches).Matches.Value | Sort-Object -Unique | Select-Object -First 40
Write-Output "### 600 کاراکتر اول index ###"
($idx -replace "[`r`n]+"," ").Substring(0,[Math]::Min(600,$idx.Length))
