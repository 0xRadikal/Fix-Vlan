param([int]$Start=1, [int]$End=4094)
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

$dc="C:\Program Files\Wireshark\dumpcap.exe"
$dev="\Device\NPF_{E48B3EFA-6CE6-49C6-84F0-69470E684ADD}"   # MonTrunk trunk port
$srcmac=[byte[]]@(0xc8,0x5b,0x76,0x27,0x07,0x9f)
$pm="C:\Windows\Temp\scan_$Start`_$End.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue

# capture ONLY inbound PPPoE discovery replies would be ideal, but keep full PPPoE to also see tags.
# Filter at capture: PPPoE discovery ethertype (tagged or not). Npcap BPF sees tagged as vlan; use broad filter.
$dur = [int](($End-$Start+1)*0.01 + 20)   # ~10ms/vlan + 20s margin
$cm=Start-Process -FilePath $dc -ArgumentList @('-i',$dev,'-w',$pm,'-a',"duration:$dur") -PassThru -WindowStyle Hidden
Start-Sleep 4

$h=[Pcap]::Open($dev)
if($h -eq [IntPtr]::Zero){ Write-Output "OPEN_FAIL"; exit 1 }
$sent=0
for($v=$Start; $v -le $End; $v++){
    $frame=New-PADI -vlan $v -srcmac $srcmac
    [Pcap]::SendOn($h,$frame) | Out-Null
    $sent++
    Start-Sleep -Milliseconds 8
}
[Pcap]::Close($h)
Write-Output "sent $sent PADIs (VLAN $Start..$End)"
# give OLT/BRAS time to answer the last ones
Start-Sleep 6
# stop capture
Stop-Process -Id $cm.Id -Force -ErrorAction SilentlyContinue
Start-Sleep 2
Write-Output ("capture file: " + $pm + " size=" + ((Get-Item $pm).Length))
Write-Output "SCAN_SEGMENT_DONE $Start-$End"
