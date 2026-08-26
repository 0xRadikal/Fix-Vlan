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
    public static string Send(string dev, byte[] frame) {
        byte[] err = new byte[256];
        IntPtr h = pcap_open_live(dev, 65536, 1, 100, err);
        if (h == IntPtr.Zero) return "OPEN_FAIL";
        int r = pcap_sendpacket(h, frame, frame.Length);
        pcap_close(h);
        return r==0 ? "SENT_OK" : "SEND_FAIL";
    }
}
'@
Add-Type -TypeDefinition $src -Language CSharp
function New-PADI([int]$vlan,[byte[]]$srcmac){
    $ms=New-Object System.IO.MemoryStream;$bw=New-Object System.IO.BinaryWriter($ms)
    $bw.Write([byte[]]@(0xff,0xff,0xff,0xff,0xff,0xff));$bw.Write($srcmac)
    $bw.Write([byte[]]@(0x81,0x00));$tci=($vlan -band 0x0FFF)
    $bw.Write([byte]([Math]::Floor($tci/256)));$bw.Write([byte]($tci -band 0xFF))
    $bw.Write([byte[]]@(0x88,0x63));$bw.Write([byte]0x11);$bw.Write([byte]0x09);$bw.Write([byte[]]@(0x00,0x00))
    $tb=[byte[]]@(0x01,0x01,0x00,0x00,0x01,0x03,0x00,0x04,0xde,0xad,0xbe,0xef)
    $bw.Write([byte]([Math]::Floor($tb.Length/256)));$bw.Write([byte]($tb.Length -band 0xFF));$bw.Write($tb)
    $f=$ms.ToArray();if($f.Length -lt 60){$f+=New-Object byte[] (60-$f.Length)};return ,$f
}
$dc=(Get-FvDumpcap)
$ts=(Get-FvTshark)
$dev=(Get-FvNpcapDevice)
$srcmac=(Get-FvSrcMacBytes)
$pm="C:\Windows\Temp\poc_cap.pcapng"
Remove-Item $pm -ErrorAction SilentlyContinue
$cm=Start-Process -FilePath $dc -ArgumentList @('-i',$dev,'-w',$pm,'-a','duration:8') -PassThru -WindowStyle Hidden
Start-Sleep 3
# send 3 PADIs on VLAN 827
$frame=New-PADI -vlan 827 -srcmac $srcmac
1..3 | ForEach-Object { [Pcap]::Send($dev,$frame) | Out-Null; Start-Sleep -Milliseconds 300 }
Write-Output "sent 3 PADI on vlan 827"
Wait-Process -Id $cm.Id -Timeout 10 -ErrorAction SilentlyContinue
Start-Sleep 1
Write-Output "--- our injected PADI seen egressing with tag? ---"
& $ts -r $pm -Y "eth.src==$srcmac && pppoe.code==0x09" -T fields -e frame.number -e vlan.id -e eth.type -e pppoe.code 2>$null
Write-Output "--- any PADO(0x07) returned? ---"
& $ts -r $pm -Y "pppoe.code==0x07" -T fields -e frame.number -e vlan.id -e eth.src 2>$null
$c=(& $ts -r $pm -Y "eth.src==$srcmac && pppoe.code==0x09 && vlan.id==827" 2>$null | Measure-Object).Count
Write-Output ("VERIFY injected tagged-827 PADI count on wire = " + $c)
