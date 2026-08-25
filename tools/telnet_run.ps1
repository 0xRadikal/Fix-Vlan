# Generic telnet runner for HG8310M. Logs in root/admin, su -> SU_WAP>, runs commands from a file.
# Reads creds from C:\Windows\Temp\mc2.txt (line0=user line1=pass). Commands from -CmdFile (one per line).
# Prints each command + its output. Use ONLY read commands unless -AllowWrite is explicitly set.
param(
  [string]$ModemIP,
  [int]$Port=23,
  [string]$CmdFile="C:\Windows\Temp\tcmds.txt",
  [int]$PerCmdMs=1400
)
. "$PSScriptRoot\fvconfig.ps1"
# NOTE: PowerShell variable names are case-insensitive, so a plain `$modemIp = ...`
# here would clobber whatever the caller passed as -ModemIP. Only fill the default.
if (-not $ModemIP) { $ModemIP = Get-FvModemIp }
$ErrorActionPreference='SilentlyContinue'
$mc=Get-Content C:\Windows\Temp\mc2.txt
$U=$mc[0];$P=$mc[1]

function Read-All($stream,$ms){
  $sb=New-Object System.Text.StringBuilder;$buf=New-Object byte[] 8192
  $sw=[Diagnostics.Stopwatch]::StartNew();Start-Sleep -Milliseconds 200
  while($sw.ElapsedMilliseconds -lt $ms){
    if($stream.DataAvailable){$n=$stream.Read($buf,0,$buf.Length);if($n -gt 0){[void]$sb.Append([Text.Encoding]::ASCII.GetString($buf,0,$n));$sw.Restart()}}
    else{Start-Sleep -Milliseconds 70}
  }
  return $sb.ToString()
}
function Send-Line($stream,$line){$b=[Text.Encoding]::ASCII.GetBytes($line+"`r`n");$stream.Write($b,0,$b.Length);$stream.Flush()}
function Negotiate($stream){
  Start-Sleep -Milliseconds 400;$buf=New-Object byte[] 4096
  if($stream.DataAvailable){$n=$stream.Read($buf,0,$buf.Length);$out=New-Object System.Collections.Generic.List[byte]
    for($i=0;$i -lt $n;$i++){if($buf[$i] -eq 255 -and $i+2 -lt $n){$cmd=$buf[$i+1];$opt=$buf[$i+2]
      if($cmd -eq 253){$out.Add(255);$out.Add(252);$out.Add($opt)}elseif($cmd -eq 251){$out.Add(255);$out.Add(254);$out.Add($opt)};$i+=2}}
    if($out.Count -gt 0){$a=$out.ToArray();$stream.Write($a,0,$a.Length);$stream.Flush()}}
}

try{
  $tcp=New-Object System.Net.Sockets.TcpClient;$tcp.Connect($ModemIP,$Port)
  $ns=$tcp.GetStream();Negotiate $ns
  [void](Read-All $ns 1500)
  Send-Line $ns $U;[void](Read-All $ns 1000)
  Send-Line $ns $P;$r=Read-All $ns 1500
  if($r -match 'wrong|incorrect|invalid'){Write-Output "LOGIN_FAIL";$ns.Close();$tcp.Close();exit 1}
  Send-Line $ns 'su';$su=Read-All $ns 1200
  if($su -match 'assword'){Send-Line $ns $P;[void](Read-All $ns 1000)}
  Write-Output "== PROMPT AFTER SU =="
  Write-Output ($su)
  $cmds=Get-Content $CmdFile
  foreach($cmd in $cmds){
    if($cmd.Trim() -eq ""){continue}
    Write-Output ("~~~~~~~~~~ CMD: " + $cmd + " ~~~~~~~~~~")
    Send-Line $ns $cmd
    Write-Output (Read-All $ns $PerCmdMs)
  }
  Send-Line $ns 'quit';Start-Sleep -Milliseconds 300;$ns.Close();$tcp.Close()
  Write-Output "== RUN_DONE =="
}catch{Write-Output ("TELNET ERR: "+$_.Exception.Message)}
