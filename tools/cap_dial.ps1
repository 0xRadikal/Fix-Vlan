[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$dc="C:\Program Files\Wireshark\dumpcap.exe"
$ethGUID="{F9893F43-53C1-407A-95EC-B62E182DAF62}"
$if="\Device\NPF_$ethGUID"
$cap="C:\Windows\Temp\pppoe_base.pcapng"
Remove-Item $cap -EA SilentlyContinue

# خواندن creds
$cr=Get-Content C:\Windows\Temp\pc.txt
$u=$cr[0]; $p=$cr[1]

# شروع capture در پس‌زمینه (فقط PPPoE discovery=0x8863 و session=0x8864 و VLAN=0x8100)
$capProc=Start-Process -FilePath $dc -ArgumentList @('-i',$if,'-w',$cap,'-f','ether proto 0x8863 or ether proto 0x8864 or vlan','-q') -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 2
Write-Output "capture started pid=$($capProc.Id)"

# قطع هر session قبلی
& rasdial "Broadband Connection" /disconnect 2>&1 | Out-Null
Start-Sleep -Seconds 1

# dial
Write-Output "### DIAL ATTEMPT ###"
$dialOut = & rasdial "Broadband Connection" $u $p 2>&1
$dialOut | ForEach-Object { Write-Output ("DIAL: " + $_) }

Start-Sleep -Seconds 4
# قطع capture
Stop-Process -Id $capProc.Id -Force -EA SilentlyContinue
Start-Sleep -Seconds 1
Write-Output "### capture file ###"
if(Test-Path $cap){ Write-Output ("SIZE=" + (Get-Item $cap).Length) } else { Write-Output "NO_CAPTURE_FILE" }
