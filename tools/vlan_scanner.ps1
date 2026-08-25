param(
    [ValidateRange(1,4094)][int]$Start=1,
    [ValidateRange(1,4094)][int]$End=4094,
    # Inter-frame gap. Start-Sleep cannot resolve finer than the Windows timer
    # tick (~15.6 ms by default), so the real gap is >= this value, never less.
    [ValidateRange(1,1000)][int]$GapMs=8
)
if ($End -lt $Start) { throw "End ($End) must be >= Start ($Start)." }
. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference='Stop'
$src = @'
using System;
using System.Runtime.InteropServices;
public static class Pcap {
    [DllImport("wpcap.dll", CallingConvention=CallingConvention.Cdecl)]
    public static extern IntPtr pcap_open_live(string dev, int snaplen, int promisc, int to_ms, byte[] errbuf);
    [DllImport("wpcap.dll", CallingConvention=CallingConvention.Cdecl)]
    public static extern int pcap_sendpacket(IntPtr p, byte[] buf, int size);
    [DllImport("wpcap.dll", CallingConvention=CallingConvention.Cdecl)]
    public static extern void pcap_close(IntPtr p);
    public static IntPtr Open(string dev){ byte[] e=new byte[256]; return pcap_open_live(dev,65536,1,50,e); }
    public static int SendOn(IntPtr h, byte[] frame){ return pcap_sendpacket(h, frame, frame.Length); }
    public static void Close(IntPtr h){ pcap_close(h); }
}
'@
Add-Type -TypeDefinition $src -Language CSharp

function New-PADI([int]$vlan,[byte[]]$srcmac){
    # Host-Uniq encodes the VLAN id (4 bytes: 'V','L', hi, lo) so PADO echoes it back
    $hi=[byte]([Math]::Floor($vlan/256)); $lo=[byte]($vlan -band 0xFF)
    $ms=New-Object System.IO.MemoryStream;$bw=New-Object System.IO.BinaryWriter($ms)
    $bw.Write([byte[]]@(0xff,0xff,0xff,0xff,0xff,0xff));$bw.Write($srcmac)
    $bw.Write([byte[]]@(0x81,0x00));$tci=($vlan -band 0x0FFF)
    $bw.Write([byte]([Math]::Floor($tci/256)));$bw.Write([byte]($tci -band 0xFF))
    $bw.Write([byte[]]@(0x88,0x63));$bw.Write([byte]0x11);$bw.Write([byte]0x09);$bw.Write([byte[]]@(0x00,0x00))
    $tb=[byte[]]@(0x01,0x01,0x00,0x00, 0x01,0x03,0x00,0x04, 0x56,0x4c,$hi,$lo)  # Service-Name empty + Host-Uniq "VL"+vlan
    $bw.Write([byte]([Math]::Floor($tb.Length/256)));$bw.Write([byte]($tb.Length -band 0xFF));$bw.Write($tb)
    $f=$ms.ToArray();if($f.Length -lt 60){$f+=New-Object byte[] (60-$f.Length)};return ,$f
}

$dc=(Get-FvDumpcap)
$dev=(Get-FvNpcapDevice)   # MonTrunk trunk port
$srcmac=(Get-FvSrcMacBytes)
$pm="C:\Windows\Temp\scan_$Start`_$End.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue

# capture ONLY inbound PPPoE discovery replies would be ideal, but keep full PPPoE to also see tags.
# Filter at capture: PPPoE discovery ethertype (tagged or not). Npcap BPF sees tagged as vlan; use broad filter.
#
# Capture window sizing — the original formula assumed a 10 ms loop step:
#     $dur = ($End-$Start+1)*0.01 + 20
# but Start-Sleep is quantised to the Windows timer tick (~15.6 ms unless some
# other process has raised the timer resolution). At 15.6 ms a full 1..4094
# sweep needs 4 + 4094*0.0156 + 6 = ~74 s, while the formula only asked dumpcap
# for 61 s: the capture stopped ~14 s (about 19% of the sweep) BEFORE the last
# PADIs were sent, so a reply to a high VLAN could never have been recorded.
#
# Size the window from the worst-case tick instead, and keep a 50% + 20 s margin.
$vlanCount   = $End - $Start + 1
$tickMs      = 15.6                                    # worst-case Windows granularity
$effGapMs    = [Math]::Max($GapMs, $tickMs)
$preRollSec  = 4                                       # dumpcap startup settle
$postRollSec = 6                                       # let late replies arrive
$loopSec     = $vlanCount * $effGapMs / 1000.0
$dur         = [int][Math]::Ceiling(($preRollSec + $loopSec + $postRollSec) * 1.5 + 20)
Write-Output ("capture window: {0}s (vlans={1}, gap>={2:N1}ms, est. sweep {3:N1}s)" -f $dur, $vlanCount, $effGapMs, $loopSec)
$cm=Start-Process -FilePath $dc -ArgumentList @('-i',$dev,'-w',$pm,'-a',"duration:$dur") -PassThru -WindowStyle Hidden
Start-Sleep 4

$h=[Pcap]::Open($dev)
if($h -eq [IntPtr]::Zero){ Write-Output "OPEN_FAIL"; exit 1 }
$sent=0
$failed=0
$swLoop=[System.Diagnostics.Stopwatch]::StartNew()
for($v=$Start; $v -le $End; $v++){
    $frame=New-PADI -vlan $v -srcmac $srcmac
    # pcap_sendpacket returns 0 on success, -1 on failure. The original code
    # discarded this, so a NIC that silently refused every injection looked
    # identical to a successful sweep that simply got no answer.
    if([Pcap]::SendOn($h,$frame) -ne 0){ $failed++ }
    $sent++
    Start-Sleep -Milliseconds $GapMs
}
$swLoop.Stop()
[Pcap]::Close($h)
Write-Output ("sent $sent PADIs (VLAN $Start..$End) in {0:N1}s; send_failures=$failed" -f $swLoop.Elapsed.TotalSeconds)
if($failed -gt 0){
    Write-Output "WARNING: $failed of $sent injections failed — a '0 PADO' result from this run is NOT trustworthy."
}
# give OLT/BRAS time to answer the last ones
Start-Sleep 6
# stop capture
Stop-Process -Id $cm.Id -Force -ErrorAction SilentlyContinue
Start-Sleep 2
if(Test-Path $pm){
    Write-Output ("capture file: " + $pm + " size=" + ((Get-Item $pm).Length))
} else {
    # Previously this threw a null-reference error that SilentlyContinue hid,
    # leaving the operator to believe a capture existed when it did not.
    Write-Output ("ERROR: capture file was never created: " + $pm)
    Write-Output "Check that dumpcap can open the device (run: dumpcap -D) and that you are elevated."
}
Write-Output "SCAN_SEGMENT_DONE $Start-$End"
