# READ-ONLY telnet login attempt with prompt-driven flow + credential fallback list.
# Tries multiple known Huawei ONT telnet cred pairs. On success, runs '?' to learn CLI, then 'su' probe.
# NOTHING is changed (only '?' help + display). Every step audited.
param([string]$ModemIP,[int]$Port=23)
. "$PSScriptRoot\fvconfig.ps1"
# NOTE: PowerShell variable names are CASE-INSENSITIVE, so $modemIp and $ModemIP
# are the SAME variable. Assigning $modemIp here would silently clobber a value
# the caller passed via -ModemIP. Only fill it in when the caller left it empty.
if (-not $ModemIP) { $ModemIP = Get-FvModemIp }
$ErrorActionPreference='SilentlyContinue'

# Candidate telnet creds. Supply them at run time - never hard-code credentials.
#   FV_TELNET_CREDS      = 'user1:pass1,user2:pass2'  (comma or semicolon separated)
#   FV_TELNET_CREDS_FILE = path to a file with one 'user:pass' per line
# Falls back to the modem web credentials (FV_MODEM_USER / FV_MODEM_PW) when unset.
# The published version shipped '<TELNET_USER>' / '<REDACTED_TELNET_PW>' literals,
# which can never authenticate against the ONT.
$creds = @()
if ($env:FV_TELNET_CREDS_FILE -and (Test-Path $env:FV_TELNET_CREDS_FILE)) {
  foreach ($line in (Get-Content $env:FV_TELNET_CREDS_FILE)) {
    if ($line -match '^\s*([^:#\s]+)\s*:\s*(.+?)\s*$') { $creds += , @($Matches[1], $Matches[2]) }
  }
} elseif ($env:FV_TELNET_CREDS) {
  foreach ($pair in ($env:FV_TELNET_CREDS -split '[;,]')) {
    if ($pair -match '^\s*([^:\s]+)\s*:\s*(.+?)\s*$') { $creds += , @($Matches[1], $Matches[2]) }
  }
}
if (-not $creds.Count) {
  try   { $creds = @(, @((Get-FvModemUser), (Get-FvModemPassword))) }
  catch { throw "No telnet credentials. Set FV_TELNET_CREDS='user:pass', FV_TELNET_CREDS_FILE, or FV_MODEM_PW." }
}

function Read-All($stream,$ms=1500){
  $sb=New-Object System.Text.StringBuilder;$buf=New-Object byte[] 4096
  $sw=[Diagnostics.Stopwatch]::StartNew();Start-Sleep -Milliseconds 250
  while($sw.ElapsedMilliseconds -lt $ms){
    if($stream.DataAvailable){ $n=$stream.Read($buf,0,$buf.Length); if($n -gt 0){[void]$sb.Append([Text.Encoding]::ASCII.GetString($buf,0,$n));$sw.Restart()} }
    else { Start-Sleep -Milliseconds 80 }
  }
  return $sb.ToString()
}
function Send-Line($stream,$line){ $b=[Text.Encoding]::ASCII.GetBytes($line+"`r`n");$stream.Write($b,0,$b.Length);$stream.Flush() }
function Negotiate($stream){
  Start-Sleep -Milliseconds 400;$buf=New-Object byte[] 4096
  if($stream.DataAvailable){
    $n=$stream.Read($buf,0,$buf.Length);$out=New-Object System.Collections.Generic.List[byte]
    for($i=0;$i -lt $n;$i++){
      if($buf[$i] -eq 255 -and $i+2 -lt $n){$cmd=$buf[$i+1];$opt=$buf[$i+2]
        if($cmd -eq 253){$out.Add(255);$out.Add(252);$out.Add($opt)}elseif($cmd -eq 251){$out.Add(255);$out.Add(254);$out.Add($opt)};$i+=2}
    }
    if($out.Count -gt 0){$a=$out.ToArray();$stream.Write($a,0,$a.Length);$stream.Flush()}
  }
}

foreach($c in $creds){
  $u=$c[0];$p=$c[1]
  Write-Output ("########## TRY user='"+$u+"' pass=<REDACTED> ##########")
  try{
    $tcp=New-Object System.Net.Sockets.TcpClient;$tcp.Connect($ModemIP,$Port)
    $ns=$tcp.GetStream();Negotiate $ns
    $b=Read-All $ns 1500   # expect "Login:"
    Send-Line $ns $u
    $null=Read-All $ns 1200  # drain the "Password:" prompt; content unused
    Send-Line $ns $p
    $r2=Read-All $ns 1800  # shell prompt OR error
    if($r2 -match 'wrong|incorrect|invalid|fail'){
      Write-Output "  -> LOGIN FAILED"
      Send-Line $ns 'quit';$ns.Close();$tcp.Close();continue
    }
    Write-Output "  -> LOGIN OK. prompt snippet:"
    Write-Output $r2
    # learn CLI (read-only)
    Send-Line $ns '?'
    Write-Output "== '?' OUTPUT =="
    Write-Output (Read-All $ns 2000)
    # some Huawei need 'su' for engineer mode
    Send-Line $ns 'su'
    $su=Read-All $ns 1500
    Write-Output "== 'su' OUTPUT =="
    Write-Output $su
    if($su -match 'assword'){ Send-Line $ns $p; Write-Output (Read-All $ns 1500) }
    Send-Line $ns '?'
    Write-Output "== '?' AFTER su =="
    Write-Output (Read-All $ns 2000)
    Send-Line $ns 'quit';$ns.Close();$tcp.Close()
    Write-Output "########## SUCCESS WITH user='$u' ##########"
    break
  }catch{ Write-Output ("  ERR: "+$_.Exception.Message) }
}
Write-Output "== DONE =="
