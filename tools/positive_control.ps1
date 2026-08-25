# POSITIVE CONTROL: inject a synthetic PADO (0x07) + PADS (0x65) onto MonTrunk while capturing,
# then confirm scan_analyze.ps1 detects them. This PROVES the detection/analyzer chain is not blind.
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

# Build a fake PADO: server MAC -> our MAC, VLAN 827, pppoed code 0x07, echo Host-Uniq "VL"+827, AC-Name tag
function New-PPPoEDisc([byte]$code,[int]$vlan,[byte[]]$dst,[byte[]]$srcmac){
    $hi=[byte]([Math]::Floor($vlan/256)); $lo=[byte]($vlan -band 0xFF)
    $ms=New-Object System.IO.MemoryStream;$bw=New-Object System.IO.BinaryWriter($ms)
    $bw.Write($dst);$bw.Write($srcmac)
    $bw.Write([byte[]]@(0x81,0x00));$tci=($vlan -band 0x0FFF)
    $bw.Write([byte]([Math]::Floor($tci/256)));$bw.Write([byte]($tci -band 0xFF))
    $bw.Write([byte[]]@(0x88,0x63));$bw.Write([byte]0x11);$bw.Write([byte]$code);$bw.Write([byte[]]@(0x00,0x00))
    # tags: AC-Name(0x0102)="TEST" + Host-Uniq(0x0103)="VL"+vlan
    $tb=[byte[]]@(0x01,0x02,0x00,0x04, 0x54,0x45,0x53,0x54, 0x01,0x03,0x00,0x04, 0x56,0x4c,$hi,$lo)
    $bw.Write([byte]([Math]::Floor($tb.Length/256)));$bw.Write([byte]($tb.Length -band 0xFF));$bw.Write($tb)
    $f=$ms.ToArray();if($f.Length -lt 60){$f+=New-Object byte[] (60-$f.Length)};return ,$f
}

$dc="C:\Program Files\Wireshark\dumpcap.exe"
$dev="\Device\NPF_{E48B3EFA-6CE6-49C6-84F0-69470E684ADD}"
$ourmac=[byte[]]@(0xc8,0x5b,0x76,0x27,0x07,0x9f)          # our host MAC (dst of a real PADO)
$fakesrv=[byte[]]@(0xf4,0x57,0x3e,0xde,0xad,0x01)         # pretend "OLT/BRAS" server MAC
$pm="C:\Windows\Temp\poscontrol.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue

$cm=Start-Process -FilePath $dc -ArgumentList @('-i',$dev,'-w',$pm,'-a','duration:12') -PassThru -WindowStyle Hidden
Start-Sleep 4
$h=[Pcap]::Open($dev)
if($h -eq [IntPtr]::Zero){ Write-Output "OPEN_FAIL"; exit 1 }
# inject fake PADO (0x07) and fake PADS (0x65), both VLAN 827, addressed TO our MAC (as a real reply would be)
$pado=New-PPPoEDisc -code 0x07 -vlan 827 -dst $ourmac -srcmac $fakesrv
$pads=New-PPPoEDisc -code 0x65 -vlan 827 -dst $ourmac -srcmac $fakesrv
1..3 | ForEach-Object { [Pcap]::SendOn($h,$pado) | Out-Null; Start-Sleep -Milliseconds 100 }
1..3 | ForEach-Object { [Pcap]::SendOn($h,$pads) | Out-Null; Start-Sleep -Milliseconds 100 }
[Pcap]::Close($h)
Write-Output "injected 3x fake PADO(0x07) + 3x fake PADS(0x65) on VLAN 827"
Start-Sleep 5
Stop-Process -Id $cm.Id -Force -ErrorAction SilentlyContinue
Start-Sleep 2
Write-Output ("capture: " + $pm + " size=" + ((Get-Item $pm).Length))
Write-Output "POSCONTROL_DONE"
