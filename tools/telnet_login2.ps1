# READ-ONLY telnet login attempt with prompt-driven flow + credential fallback list.
# Tries multiple known Huawei ONT telnet cred pairs. On success, runs '?' to learn CLI, then 'su' probe.
# NOTHING is changed (only '?' help + display). Every step audited.
param([string]$ModemIP="192.168.100.1",[int]$Port=23)
$ErrorActionPreference='SilentlyContinue'

# candidate telnet creds (user,pass). Order: most likely first per research.
$creds = @(
  @('<TELNET_USER>','<REDACTED_TELNET_PW>'),
  @('telecomadmin','<REDACTED_WEB_PW>'),
  @('admin','<REDACTED_TELNET_PW4>'),
  @('<TELNET_USER>','<REDACTED_TELNET_PW2>'),
  @('admin','<REDACTED_TELNET_PW3>')
)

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
    $r1=Read-All $ns 1200  # expect "Password:"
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
