[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$if="\Device\NPF_{F9893F43-53C1-407A-95EC-B62E182DAF62}"
$cap="C:\Windows\Temp\pppoe1.pcapng"
Remove-Item $cap -EA SilentlyContinue
$cr=Get-Content C:\Windows\Temp\pc.txt; $u=$cr[0]; $p=$cr[1]

# capture همه چیز روی Ethernet برای 12 ثانیه (بدون فیلتر vlan که مشکل داشت)
$p1=Start-Process -FilePath $dc -ArgumentList @('-i',$if,'-w',$cap,'-a','duration:12') -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 2
& rasdial "Broadband Connection" /disconnect 2>&1 | Out-Null
Start-Sleep -Milliseconds 800
Write-Output "### DIAL ###"
$d = & rasdial "Broadband Connection" $u $p 2>&1
$d | Where-Object {$_ -match 'error|Connect|success|\d{3}'} | ForEach-Object { Write-Output ("DIAL: " + $_) }
# صبر تا capture تمام شود
$p1.WaitForExit(15000) | Out-Null
Write-Output "### CAPTURE SIZE ###"
if(Test-Path $cap){ "SIZE=" + (Get-Item $cap).Length } else { "NO_FILE" }
