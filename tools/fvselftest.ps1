# ==============================================================================
#  fvselftest.ps1 — prove the toolchain is not blind BEFORE trusting any result
# ==============================================================================
#  THE PROBLEM THIS SOLVES
#  -----------------------
#  The whole investigation hinges on a negative result ("0 PADO on every VLAN").
#  A negative result is only evidence if the measuring instrument is known to
#  work. The original analyzer filtered on `pppoed.code`, which does not exist:
#
#      $ tshark -r cap.pcapng -Y "pppoed.code==0x07"
#      tshark: Neither "pppoed.code" nor "0x07" are field or protocol names.
#
#  tshark ABORTS — it does not return "0 matches". Because the callers redirect
#  stderr to $null and set ErrorActionPreference='SilentlyContinue', the operator
#  saw an empty result and read it as "no PADO", when in fact no search ran at
#  all. A real PADO would have been missed.
#
#  This script removes that whole failure class: it synthesises a pcap that
#  CONTAINS a known PADI/PADO/PADS/PADR/PADT set, then asserts that every field
#  name and display filter used by the repository finds exactly what it should.
#  If anything here fails, no capture result from these tools may be trusted.
#
#  It needs no hardware, no ONT and no Npcap — only tshark. Run it on any machine.
#
#      .\fvselftest.ps1
#      .\fvselftest.ps1 -KeepPcap     # leave the generated pcap for inspection
#
#  Exit code 0 = the toolchain is trustworthy; 1 = do not trust any result.
# ==============================================================================
[CmdletBinding()]
param(
    [switch]$KeepPcap,
    [string]$WorkDir = $env:TEMP
)

. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference = 'Stop'

if (-not $WorkDir) { $WorkDir = [System.IO.Path]::GetTempPath() }
$pcap = Join-Path $WorkDir 'fv_selftest.pcap'

$script:pass = 0
$script:fail = 0

function Assert-Equal {
    param([string]$Name, $Actual, $Expected)
    if ("$Actual" -eq "$Expected") {
        $script:pass++
        Write-Output ("  [PASS] {0}  = {1}" -f $Name, $Actual)
    } else {
        $script:fail++
        Write-Output ("  [FAIL] {0}  = {1}   (expected {2})" -f $Name, $Actual, $Expected)
    }
}

# ------------------------------------------------------------------------------
# Build one 802.1Q-tagged PPPoE Discovery frame, byte-for-byte identical in
# layout to what vlan_scanner.ps1 / positive_control.ps1 put on the wire.
# ------------------------------------------------------------------------------
function New-TestFrame {
    param(
        [byte]$Code,
        [int]$Vlan,
        [byte[]]$Dst,
        [byte[]]$Src,
        [byte[]]$Tags
    )
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write($Dst)
    $bw.Write($Src)
    $bw.Write([byte[]]@(0x81, 0x00))                       # 802.1Q TPID
    $tci = ($Vlan -band 0x0FFF)
    $bw.Write([byte]([Math]::Floor($tci / 256)))
    $bw.Write([byte]($tci -band 0xFF))
    $bw.Write([byte[]]@(0x88, 0x63))                       # PPPoE Discovery
    $bw.Write([byte]0x11)                                  # version 1 / type 1
    $bw.Write($Code)
    $bw.Write([byte[]]@(0x00, 0x00))                       # session id 0
    $bw.Write([byte]([Math]::Floor($Tags.Length / 256)))
    $bw.Write([byte]($Tags.Length -band 0xFF))
    $bw.Write($Tags)
    $bw.Flush()
    $f = $ms.ToArray()
    if ($f.Length -lt 60) { $f += New-Object byte[] (60 - $f.Length) }
    return , $f
}

function Write-TestPcap {
    param([string]$Path, [byte[][]]$Frames)
    $fs = [System.IO.File]::Create($Path)
    $bw = New-Object System.IO.BinaryWriter($fs)
    # classic libpcap global header, little-endian, LINKTYPE_ETHERNET (1).
    # 0xa1b2c3d4 exceeds [int32] and PowerShell parses the literal as a signed
    # value, so build the magic explicitly to avoid an overflow on the cast.
    $bw.Write([uint32]::Parse('a1b2c3d4', 'AllowHexSpecifier'))
    $bw.Write([uint16]2); $bw.Write([uint16]4)
    $bw.Write([int32]0); $bw.Write([uint32]0); $bw.Write([uint32]65535); $bw.Write([uint32]1)
    $ts = 1700000000
    foreach ($f in $Frames) {
        $bw.Write([uint32]$ts); $bw.Write([uint32]0)
        $bw.Write([uint32]$f.Length); $bw.Write([uint32]$f.Length)
        $bw.Write($f)
        $ts++
    }
    $bw.Flush(); $bw.Close(); $fs.Close()
}

Write-Output "================== PPPoE/VLAN/GPON TOOLCHAIN SELF-TEST =================="

# --- 0) tshark must be locatable ---------------------------------------------
try {
    $ts = Get-FvTshark
    Write-Output ("tshark: " + $ts)
    Write-Output ("version: " + ((& $ts -v 2>$null) | Select-Object -First 1))
} catch {
    Write-Output ("[FATAL] " + $_.Exception.Message)
    exit 1
}

# --- 1) synthesise the reference capture -------------------------------------
$vlan   = 827
$hi     = [byte]([Math]::Floor($vlan / 256))
$lo     = [byte]($vlan -band 0xFF)
$ourMac = [byte[]]@(0x02, 0x00, 0x00, 0x00, 0x00, 0x01)    # locally-administered, not real hardware
$srvMac = [byte[]]@(0x02, 0x00, 0x00, 0x00, 0x00, 0x02)
$bcast  = [byte[]]@(0xff, 0xff, 0xff, 0xff, 0xff, 0xff)

# Service-Name(0x0101) empty + Host-Uniq(0x0103) = "VL" + hi + lo
$padiTags = [byte[]]@(0x01, 0x01, 0x00, 0x00, 0x01, 0x03, 0x00, 0x04, 0x56, 0x4c, $hi, $lo)
# AC-Name(0x0102)="TEST" + Host-Uniq
$replyTags = [byte[]]@(0x01, 0x02, 0x00, 0x04, 0x54, 0x45, 0x53, 0x54, 0x01, 0x03, 0x00, 0x04, 0x56, 0x4c, $hi, $lo)

Write-TestPcap -Path $pcap -Frames @(
    (New-TestFrame -Code 0x09 -Vlan $vlan -Dst $bcast  -Src $ourMac -Tags $padiTags),   # PADI
    (New-TestFrame -Code 0x07 -Vlan $vlan -Dst $ourMac -Src $srvMac -Tags $replyTags),  # PADO
    (New-TestFrame -Code 0x19 -Vlan $vlan -Dst $srvMac -Src $ourMac -Tags $replyTags),  # PADR
    (New-TestFrame -Code 0x65 -Vlan $vlan -Dst $ourMac -Src $srvMac -Tags $replyTags),  # PADS
    (New-TestFrame -Code 0xa7 -Vlan $vlan -Dst $ourMac -Src $srvMac -Tags $replyTags)   # PADT
)
Write-Output ("reference pcap: {0} ({1} bytes, 5 frames)" -f $pcap, (Get-Item $pcap).Length)

$ourMacStr = (($ourMac | ForEach-Object { '{0:x2}' -f $_ }) -join ':')

function Count-Filter { param([string]$Filter) return (& $ts -r $pcap -Y $Filter 2>$null | Measure-Object).Count }

# --- 2) the frames must dissect as PPPoE Discovery at all --------------------
Write-Output ""
Write-Output "--- A) capture sanity ---"
Assert-Equal 'total frames'        (& $ts -r $pcap 2>$null | Measure-Object).Count 5
Assert-Equal 'pppoed frames'       (Count-Filter 'pppoed') 5
Assert-Equal 'vlan-tagged frames'  (Count-Filter "vlan.id==$vlan") 5

# --- 3) THE CRITICAL CHECK: the code field must actually work ----------------
# This is the exact regression that made the original analyzer blind.
Write-Output ""
Write-Output "--- B) PPPoE code field (the blind-analyzer regression) ---"
Assert-Equal 'PADI  pppoe.code==0x09' (Count-Filter 'pppoe.code==0x09') 1
Assert-Equal 'PADO  pppoe.code==0x07' (Count-Filter 'pppoe.code==0x07') 1
Assert-Equal 'PADR  pppoe.code==0x19' (Count-Filter 'pppoe.code==0x19') 1
Assert-Equal 'PADS  pppoe.code==0x65' (Count-Filter 'pppoe.code==0x65') 1
Assert-Equal 'PADT  pppoe.code==0xa7' (Count-Filter 'pppoe.code==0xa7') 1
Assert-Equal 'PADO|PADS combined'     (Count-Filter '(pppoe.code==0x07 || pppoe.code==0x65)') 2

# The wrong name must be proven to be an ERROR, not a legitimate zero.
#
# The discriminator is the EXIT CODE, not the message text. tshark rewords this
# diagnostic between releases and the wording is not part of any stable API:
#
#   tshark 3.6.x : 'Neither "pppoed.code" nor "0x07" are field or protocol
#                   names.'                                        -> exit 2
#   tshark 4.2.x : 'Constant expression is invalid.'               -> exit 4
#                  (WS_EXIT_INVALID_FILTER, include/ws_exit_codes.h)
#
# An earlier version of this check matched on the 3.6 wording and therefore
# reported a false FAIL on tshark 4.x even though tshark behaved correctly.
# What actually has to be true is the property this whole script exists to
# prove: a bogus field name makes tshark ABORT, so an empty result set can
# never be mistaken for "0 PADO". A non-zero exit is exactly that property,
# and it is stable across every tshark release. The valid-filter control below
# pins the other side of the invariant so the test cannot pass vacuously.
$errOut  = (& $ts -r $pcap -Y 'pppoed.code==0x07' 2>&1 | Out-String)
$badExit = $LASTEXITCODE
(& $ts -r $pcap -Y 'pppoe.code==0x07' 2>&1) | Out-Null
$goodExit = $LASTEXITCODE
# Running tshark as root prints an unrelated privilege warning first, so report
# the first line that is actually the filter diagnostic.
$firstLine = (($errOut -split "`r?`n") |
    Where-Object { $_.Trim() -and $_ -notmatch 'Running as user' } |
    Select-Object -First 1)
if (-not $firstLine) { $firstLine = '(no diagnostic text)' }

if ($badExit -ne 0 -and $goodExit -eq 0) {
    $script:pass++
    Write-Output ("  [PASS] 'pppoed.code' correctly rejected by tshark (exit {0}; valid filter exits {1}) — proves it is an error, not a 0 result" -f $badExit, $goodExit)
    Write-Output ("         tshark said: {0}" -f $firstLine)
} else {
    $script:fail++
    Write-Output ("  [FAIL] 'pppoed.code' behaved unexpectedly: bad-filter exit={0}, valid-filter exit={1}, message: {2}" -f $badExit, $goodExit, $firstLine)
}

# --- 4) every -e field used in the repo must extract a value -----------------
Write-Output ""
Write-Output "--- C) extraction fields ---"
$codes = (& $ts -r $pcap -T fields -e pppoe.code 2>$null) -join ','
Assert-Equal '-e pppoe.code' $codes '0x09,0x07,0x19,0x65,0xa7'

$hu = (& $ts -r $pcap -Y 'pppoe.code==0x07' -T fields -e pppoed.tags.host_uniq 2>$null).Trim()
Assert-Equal '-e pppoed.tags.host_uniq' $hu ('564c{0:x2}{1:x2}' -f $hi, $lo)

$vid = (& $ts -r $pcap -Y 'pppoe.code==0x07' -T fields -e vlan.id 2>$null).Trim()
Assert-Equal '-e vlan.id' $vid $vlan

# Host-Uniq must round-trip back to the VLAN it encodes.
$decoded = [Convert]::ToInt32($hu.Substring(4, 2), 16) * 256 + [Convert]::ToInt32($hu.Substring(6, 2), 16)
Assert-Equal 'Host-Uniq decodes to VLAN' $decoded $vlan
Assert-Equal 'Host-Uniq ASCII prefix' ([Text.Encoding]::ASCII.GetString(@([Convert]::ToByte($hu.Substring(0,2),16), [Convert]::ToByte($hu.Substring(2,2),16)))) 'VL'

# --- 5) well-formedness proof used before concluding "no reply" --------------
Write-Output ""
Write-Output "--- D) our PADI is provably well-formed ---"
# Our MAC sources both the PADI (0x09) and the PADR (0x19), so the structural
# filter alone matches 2 frames; pin the code to isolate the PADI itself.
Assert-Equal 'tagged PPPoE-discovery from us' (Count-Filter "eth.src==$ourMacStr && eth.type==0x8100 && vlan.etype==0x8863") 2
Assert-Equal 'well-formed tagged PADI'        (Count-Filter "eth.src==$ourMacStr && eth.type==0x8100 && vlan.etype==0x8863 && pppoe.code==0x09") 1

# --- 6) direction filters must isolate inbound replies ----------------------
Write-Output ""
Write-Output "--- E) direction filters ---"
Assert-Equal 'inbound (not ours)'   (Count-Filter "pppoed && eth.src!=$ourMacStr") 3
Assert-Equal 'inbound PADO/PADS'    (Count-Filter "(pppoe.code==0x07 || pppoe.code==0x65) && eth.src!=$ourMacStr") 2
Assert-Equal 'outbound (ours)'      (Count-Filter "pppoed && eth.src==$ourMacStr") 2

# --- 7) negative control: a VLAN with no traffic must report zero -----------
Write-Output ""
Write-Output "--- F) negative control (a true zero must still be zero) ---"
Assert-Equal 'PADO on unused VLAN 1234' (Count-Filter 'pppoe.code==0x07 && vlan.id==1234') 0

# --- 8) VLAN encode/decode over the whole sweep range -----------------------
Write-Output ""
Write-Output "--- G) VLAN <-> Host-Uniq round trip, 1..4094 ---"
$bad = 0
for ($v = 1; $v -le 4094; $v++) {
    $h = [Math]::Floor($v / 256); $l = $v -band 0xFF
    if ((($h * 256) + $l) -ne ($v -band 0x0FFF)) { $bad++ }
}
Assert-Equal 'encode/decode mismatches' $bad 0

# --- summary ----------------------------------------------------------------
if (-not $KeepPcap) { Remove-Item $pcap -ErrorAction SilentlyContinue }

Write-Output ""
Write-Output "========================================================================"
Write-Output ("RESULT: {0} passed, {1} failed" -f $script:pass, $script:fail)
if ($script:fail -gt 0) {
    Write-Output "TOOLCHAIN IS NOT TRUSTWORTHY — do not treat any '0 PADO' result as evidence."
    exit 1
}
Write-Output "TOOLCHAIN VERIFIED — a '0 PADO' result from these tools is meaningful."
exit 0
