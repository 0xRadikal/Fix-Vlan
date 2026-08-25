# READ-ONLY telnet probe of HG8310M. Raw TCP socket (no telnet.exe dependency).
# Logs in as telecomadmin, then issues ONLY safe read/help commands to learn the CLI.
# NOTHING is changed. Every command sent is echoed to output for full auditability.
param(
  [string]$ModemIP,
  [int]$Port=23
)
. "$PSScriptRoot\fvconfig.ps1"
# NOTE: PowerShell variable names are case-insensitive, so a plain `$modemIp = ...`
# here would clobber whatever the caller passed as -ModemIP. Only fill the default.
if (-not $ModemIP) { $ModemIP = Get-FvModemIp }
$ErrorActionPreference='SilentlyContinue'

# credentials pulled from a local file on Windows (never printed): C:\Windows\Temp\mc.txt line0=user line1=pass
$mc = Get-Content C:\Windows\Temp\mc.txt
$USER = $mc[0]
$PASS = $mc[1]

function Read-All($stream,$ms=1500){
  $sb = New-Object System.Text.StringBuilder
  $buf = New-Object byte[] 4096
  $sw=[Diagnostics.Stopwatch]::StartNew()
  Start-Sleep -Milliseconds 300
  while($sw.ElapsedMilliseconds -lt $ms){
    if($stream.DataAvailable){
      $n=$stream.Read($buf,0,$buf.Length)
      if($n -gt 0){ [void]$sb.Append([Text.Encoding]::ASCII.GetString($buf,0,$n)); $sw.Restart() }
    } else { Start-Sleep -Milliseconds 100 }
  }
  return $sb.ToString()
}
function Send-Line($stream,$line){
  $b=[Text.Encoding]::ASCII.GetBytes($line + "`r`n")
  $stream.Write($b,0,$b.Length); $stream.Flush()
}
# Telnet IAC negotiation: refuse all DO/WILL to keep it simple (send WONT/DONT)
function Negotiate($stream){
  Start-Sleep -Milliseconds 400
  $buf=New-Object byte[] 4096
  if($stream.DataAvailable){
    $n=$stream.Read($buf,0,$buf.Length)
    $out=New-Object System.Collections.Generic.List[byte]
    for($i=0;$i -lt $n;$i++){
      if($buf[$i] -eq 255 -and $i+2 -lt $n){
        $cmd=$buf[$i+1]; $opt=$buf[$i+2]
        # DO(253)->WONT(252); WILL(251)->DONT(254)
        if($cmd -eq 253){ $out.Add(255);$out.Add(252);$out.Add($opt) }
        elseif($cmd -eq 251){ $out.Add(255);$out.Add(254);$out.Add($opt) }
        $i+=2
      }
    }
    if($out.Count -gt 0){ $a=$out.ToArray(); $stream.Write($a,0,$a.Length); $stream.Flush() }
  }
}

try{
  $tcp=New-Object System.Net.Sockets.TcpClient
  $tcp.Connect($ModemIP,$Port)
  $ns=$tcp.GetStream()
  Write-Output "== CONNECTED =="
  Negotiate $ns
  $banner = Read-All $ns 1500
  Write-Output "== BANNER/LOGIN PROMPT =="
  Write-Output $banner
  # send username
  Send-Line $ns $USER
  Start-Sleep -Milliseconds 500
  $r = Read-All $ns 1200
  Write-Output "== AFTER USER =="
  Write-Output $r
  # send password
  Send-Line $ns $PASS
  Start-Sleep -Milliseconds 800
  $r = Read-All $ns 1500
  Write-Output "== AFTER PASS (should be shell prompt) =="
  Write-Output $r

  # READ-ONLY discovery commands. '?' lists commands on Huawei diagnose shell.
  foreach($cmd in @('?','help','display version','display sysinfo')){
    Write-Output ("== CMD: " + $cmd + " ==")
    Send-Line $ns $cmd
    Start-Sleep -Milliseconds 700
    Write-Output (Read-All $ns 1800)
  }

  # try to exit cleanly
  Send-Line $ns 'quit'
  Start-Sleep -Milliseconds 300
  $ns.Close(); $tcp.Close()
  Write-Output "== DONE =="
}catch{
  Write-Output ("TELNET ERR: " + $_.Exception.Message)
}
