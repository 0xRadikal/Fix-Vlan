. C:\Windows\Temp\hwlib.ps1
$ErrorActionPreference='SilentlyContinue'
$c = $null
try { $c = HW-Connect } catch { Write-Output ("connect err: "+$_.Exception.Message) }
Start-Sleep -Milliseconds 500

# Test which pages actually return content
$pages = @(
  "/html/ssmp/deviceinfo/deviceinfo.asp",
  "/html/ssmp/deviceinfo/deviceinfocut.asp",
  "/html/amp/opticinfo/opticinfo.asp",
  "/html/amp/ethinfo/ethinfo.asp",
  "/html/amp/ethinfo/ethinfo_cut.asp"
)
foreach($p in $pages){
  $ct = HW-Get $p
  $len = 0; if($ct){ $len = $ct.Length }
  Write-Output ("PAGE " + $p + "  len=" + $len)
}
Write-Output "----- opticinfo raw (first matches) -----"
$oi = HW-Get "/html/amp/opticinfo/opticinfo.asp"
if($oi){
  $idx = $oi.IndexOf("OpticInfo")
  if($idx -lt 0){ $idx = $oi.IndexOf("Optic") }
  if($idx -ge 0){ Write-Output ($oi.Substring($idx, [Math]::Min(600, $oi.Length-$idx))) }
  else { Write-Output ("no Optic token; head: " + $oi.Substring(0,[Math]::Min(300,$oi.Length))) }
}
Write-Output "----- deviceinfo raw (first matches) -----"
$di = HW-Get "/html/ssmp/deviceinfo/deviceinfo.asp"
if($di){
  $idx = $di.IndexOf("Serial")
  if($idx -lt 0){ $idx = $di.IndexOf("SN") }
  if($idx -ge 0){ Write-Output ($di.Substring([Math]::Max(0,$idx-40), [Math]::Min(500, $di.Length-[Math]::Max(0,$idx-40)))) }
  else { Write-Output ("no Serial token; head: " + $di.Substring(0,[Math]::Min(300,$di.Length))) }
}
