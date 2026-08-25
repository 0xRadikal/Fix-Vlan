$ErrorActionPreference='Stop'
# ---- C# wpcap P/Invoke: open device, send one raw frame ----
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
    [DllImport("wpcap.dll", CallingConvention=CallingConvention.Cdecl)]
    public static extern IntPtr pcap_geterr(IntPtr p);

    public static string Send(string dev, byte[] frame) {
        byte[] err = new byte[256];
        IntPtr h = pcap_open_live(dev, 65536, 1, 100, err);
        if (h == IntPtr.Zero) return "OPEN_FAIL: " + System.Text.Encoding.ASCII.GetString(err).TrimEnd('\0');
        int r = pcap_sendpacket(h, frame, frame.Length);
        string res;
        if (r == 0) res = "SENT_OK len=" + frame.Length;
        else res = "SEND_FAIL: " + Marshal.PtrToStringAnsi(pcap_geterr(h));
        pcap_close(h);
        return res;
    }
}
'@
Add-Type -TypeDefinition $src -Language CSharp

# ---- build a tagged PADI frame ----
function New-PADI([int]$vlan, [byte[]]$srcmac) {
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    # dst broadcast
    $bw.Write([byte[]]@(0xff,0xff,0xff,0xff,0xff,0xff))
    # src
    $bw.Write($srcmac)
    # 802.1Q
    $bw.Write([byte[]]@(0x81,0x00))
    $tci = ($vlan -band 0x0FFF)   # PRI=0
    $bw.Write([byte]([Math]::Floor($tci/256)))
    $bw.Write([byte]($tci -band 0xFF))
    # inner ethertype PPPoE Discovery
    $bw.Write([byte[]]@(0x88,0x63))
    # PPPoE header: ver/type=0x11, code=0x09 (PADI), session=0x0000
    $bw.Write([byte]0x11)
    $bw.Write([byte]0x09)
    $bw.Write([byte[]]@(0x00,0x00))
    # payload tags: Service-Name (0x0101) len0 + Host-Uniq (0x0103) len4
    $tags = New-Object System.IO.MemoryStream
    $tw = New-Object System.IO.BinaryWriter($tags)
    $tw.Write([byte[]]@(0x01,0x01,0x00,0x00))            # Service-Name, empty
    $tw.Write([byte[]]@(0x01,0x03,0x00,0x04))            # Host-Uniq, len 4
    $tw.Write([byte[]]@(0xde,0xad,0xbe,0xef))            # host-uniq value
    $tb = $tags.ToArray()
    # PPPoE length = tags length
    $len = $tb.Length
    $bw.Write([byte]([Math]::Floor($len/256)))
    $bw.Write([byte]($len -band 0xFF))
    $bw.Write($tb)
    $frame = $ms.ToArray()
    # pad to min 60 bytes (without FCS)
    if ($frame.Length -lt 60) { $frame += New-Object byte[] (60 - $frame.Length) }
    return ,$frame
}

$dev = "\Device\NPF_{E48B3EFA-6CE6-49C6-84F0-69470E684ADD}"   # MonTrunk
$srcmac = [byte[]]@(0xc8,0x5b,0x76,0x27,0x07,0x9f)            # our Realtek MAC
$frame = New-PADI -vlan 827 -srcmac $srcmac
Write-Output ("frame bytes: " + (($frame | ForEach-Object { $_.ToString('x2') }) -join ' '))
$res = [Pcap]::Send($dev, $frame)
Write-Output ("send result: " + $res)
