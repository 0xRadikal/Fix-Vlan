# Full modem CONFIG BACKUP (read-only download). Logs in via web (telecomadmin) and
# downloads the encrypted config file hw_ctree.xml through the Huawei backup endpoint(s).
# Saves to C:\Windows\Temp\modem_backup\ with a timestamp. NOTHING is changed on the modem.
$ErrorActionPreference='SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls
$base="http://192.168.100.1"
$bk="C:\Windows\Temp\modem_backup"
New-Item -ItemType Directory -Path $bk -Force | Out-Null
$stamp=Get-Date -Format "yyyyMMdd_HHmmss"

$s=$null
try{
  $null=Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 12
  $cnt=(Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content.Trim() -replace '[^0-9A-Fa-f]',''
  $s.Cookies.Add((New-Object System.Net.Cookie("Cookie","body:Language:english:id=-1","/","192.168.100.1")))
  $pw=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('<REDACTED_WEB_PW>'))
  $body="UserName=telecomadmin&PassWord=$pw&x.X_HW_Token=$cnt"
  $login=Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 3
  Write-Output ("web login http="+$login.StatusCode)
}catch{ Write-Output ("LOGIN ERR: "+$_.Exception.Message) }

# Candidate backup endpoints across Huawei ONT firmwares
$eps=@(
  "/backupsettings.conf",
  "/html/ssmp/backup/backup.asp",
  "/html/amp/config/config.asp",
  "/backup.cgi",
  "/hw_ctree.xml"
)
foreach($e in $eps){
  try{
    $r=Invoke-WebRequest -Uri "$base$e" -WebSession $s -UseBasicParsing -TimeoutSec 20
    $len=$r.RawContentLength; if(-not $len){$len=$r.Content.Length}
    Write-Output ("EP "+$e+"  http="+$r.StatusCode+"  len="+$len)
    if($r.StatusCode -eq 200 -and $len -gt 200){
      $fn="$bk\config_$stamp" + ($e -replace '[/\\:]','_')
      [IO.File]::WriteAllBytes($fn, $r.Content)  # if byte[]
      if(-not (Test-Path $fn)){ Set-Content -Path $fn -Value $r.Content }
      Write-Output ("   SAVED -> "+$fn)
    }
  }catch{ Write-Output ("EP "+$e+"  ERR="+$_.Exception.Message) }
}
Write-Output ("BACKUP DIR CONTENTS:")
Get-ChildItem $bk | Select-Object Name,Length | Format-Table -Auto | Out-String
