# ==============================================================================
#  fvconfig.ps1 — shared configuration + environment resolution for the toolkit
# ==============================================================================
#  WHY THIS FILE EXISTS
#  --------------------
#  The original tools hard-coded three classes of environment-specific values:
#
#    1. a real host MAC address  (privacy leak: the README claims all MACs are masked)
#    2. a specific Npcap device GUID  (\Device\NPF_{...}) — unique per machine
#    3. an absolute Wireshark install path  (C:\Program Files\Wireshark\...)
#
#  and, after the public release was scrubbed, several scripts were left with the
#  literal placeholder text  '<REDACTED_MAC>' / '<REDACTED_WEB_PW>'  being used as
#  a *live value*. Placed inside a tshark display filter that produces
#      tshark: Syntax error near "<".
#  and the surrounding scripts swallow stderr, so the failure is silent and a
#  "0 PADO" result looks like real evidence when it is actually a broken command.
#
#  This module resolves every one of those values at run time, with an explicit
#  error when a value genuinely cannot be determined. Nothing is ever guessed.
#
#  USAGE (dot-source from any tool):
#      . "$PSScriptRoot\fvconfig.ps1"
#      $mac = Get-FvSrcMac                 # 'aa:bb:cc:dd:ee:ff'
#      $ts  = Get-FvTshark                 # full path to tshark.exe
#
#  OVERRIDES (all optional, environment variables take precedence):
#      FV_SRC_MAC        e.g. 'aa:bb:cc:dd:ee:ff'   host/adapter MAC
#      FV_MONTRUNK_MAC   e.g. '02:00:00:00:00:01'    Hyper-V monitor vNIC MAC
#      FV_NPCAP_DEV      e.g. '\Device\NPF_{GUID}'  capture/inject device
#      FV_NPCAP_DEV_PHYS / FV_PHYS_ADAPTER          physical NIC (below vSwitch)
#      FV_NPCAP_DEV_VNIC / FV_VNIC_ADAPTER          VLAN vEthernet vNIC
#      FV_ADAPTER        e.g. 'MonTrunk'            adapter name to derive MAC from
#      FV_WIRESHARK_DIR  e.g. 'D:\Tools\Wireshark'  Wireshark install directory
#      FV_MODEM_IP       default 192.168.100.1
#      FV_MODEM_USER     default telecomadmin
#      FV_MODEM_PW       web UI password  (NEVER hard-code it in a script)
# ==============================================================================

Set-StrictMode -Version Latest

# ------------------------------------------------------------------------------
# Normalise a MAC into tshark/Wireshark display-filter form: aa:bb:cc:dd:ee:ff
# Accepts  AA-BB-CC-DD-EE-FF | AABBCCDDEEFF | aa:bb:...  -> lower-case colon form
# ------------------------------------------------------------------------------
function Convert-FvMac {
    param([Parameter(Mandatory)][string]$Mac)
    $h = ($Mac -replace '[^0-9A-Fa-f]', '').ToLower()
    if ($h.Length -ne 12) { throw "Invalid MAC '$Mac' (expected 12 hex digits, got $($h.Length))" }
    return (($h -split '(.{2})' | Where-Object { $_ }) -join ':')
}

# Windows form used by Get-NetAdapter / netsh: AA-BB-CC-DD-EE-FF (upper, dashes).
# Needed when comparing against $adapter.MacAddress, which uses that notation.
function Convert-FvMacToWindows {
    param([Parameter(Mandatory)][string]$Mac)
    return (Convert-FvMac $Mac).Replace(':', '-').ToUpper()
}

# First three octets (OUI) in Windows notation, e.g. 'AA-BB-CC' — for -like prefix
# matching of a vendor's adapters without hard-coding a full address.
function Get-FvSrcOuiWindows {
    return (Convert-FvMacToWindows (Get-FvSrcMac)).Substring(0, 8)
}

# Same value as a [byte[]] for raw frame construction (pcap_sendpacket).
function Convert-FvMacToBytes {
    param([Parameter(Mandatory)][string]$Mac)
    $h = ($Mac -replace '[^0-9A-Fa-f]', '')
    if ($h.Length -ne 12) { throw "Invalid MAC '$Mac' (expected 12 hex digits)" }
    return [byte[]]( 0..5 | ForEach-Object { [Convert]::ToByte($h.Substring($_ * 2, 2), 16) } )
}

# ------------------------------------------------------------------------------
# Resolve the source MAC used to send PADIs / to filter "our own" frames.
#   1) $env:FV_SRC_MAC              (explicit override — always wins)
#   2) MAC of $env:FV_ADAPTER        (if that adapter exists)
#   3) MAC of the first Up, non-loopback physical adapter
# Throws a clear, actionable error instead of returning a placeholder string.
# ------------------------------------------------------------------------------
function Get-FvSrcMac {
    param([string]$AdapterName = $env:FV_ADAPTER)

    if ($env:FV_SRC_MAC) { return Convert-FvMac $env:FV_SRC_MAC }

    if (Get-Command Get-NetAdapter -ErrorAction SilentlyContinue) {
        $a = $null
        if ($AdapterName) {
            $a = Get-NetAdapter -Name $AdapterName -ErrorAction SilentlyContinue
        }
        if (-not $a) {
            $a = Get-NetAdapter -Physical -ErrorAction SilentlyContinue |
                 Where-Object { $_.Status -eq 'Up' } |
                 Sort-Object ifIndex | Select-Object -First 1
        }
        if ($a -and $a.MacAddress) { return Convert-FvMac $a.MacAddress }
    }

    throw "Cannot determine source MAC. Set FV_SRC_MAC (e.g. `$env:FV_SRC_MAC='aa:bb:cc:dd:ee:ff') or FV_ADAPTER."
}

function Get-FvSrcMacBytes { return Convert-FvMacToBytes (Get-FvSrcMac) }

# MAC of the Hyper-V monitor/trunk vNIC. Optional: returns $null when unset,
# so callers can omit that clause from a filter instead of emitting broken syntax.
function Get-FvMonTrunkMac {
    if ($env:FV_MONTRUNK_MAC) { return Convert-FvMac $env:FV_MONTRUNK_MAC }
    return $null
}

# ------------------------------------------------------------------------------
# Locate tshark / dumpcap without hard-coding an install path.
#   1) $env:FV_WIRESHARK_DIR
#   2) PATH
#   3) the standard 64-bit / 32-bit Windows install locations
#
# PORTABILITY: the executable is 'tshark.exe' on Windows but plain 'tshark' on
# Linux/macOS. Probing only the '.exe' name made FV_WIRESHARK_DIR silently
# useless off Windows (it tested for '/usr/bin/tshark.exe', which never exists),
# so the directory hint was ignored and only the PATH lookup ever worked. Both
# candidate names are now tried, and the error message names the file the
# current platform actually expects.
# ------------------------------------------------------------------------------
function Get-FvWiresharkTool {
    param([Parameter(Mandatory)][ValidateSet('tshark', 'dumpcap')][string]$Name)

    # $IsWindows is absent on Windows PowerShell 5.1, where the platform is
    # Windows by definition; treat "not defined" as Windows.
    $onWindows = if ($null -eq $IsWindows) { $true } else { $IsWindows }
    $candidates = if ($onWindows) { @("$Name.exe", $Name) } else { @($Name, "$Name.exe") }
    $exe = $candidates[0]

    if ($env:FV_WIRESHARK_DIR) {
        foreach ($c in $candidates) {
            $p = Join-Path $env:FV_WIRESHARK_DIR $c
            if (Test-Path $p) { return $p }
        }
    }
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    foreach ($d in @("$env:ProgramFiles\Wireshark", "${env:ProgramFiles(x86)}\Wireshark")) {
        if (-not $d) { continue }
        foreach ($c in $candidates) {
            $p = Join-Path $d $c
            if (Test-Path $p) { return $p }
        }
    }
    throw "$exe not found. Install Wireshark or set FV_WIRESHARK_DIR to its folder."
}

function Get-FvTshark  { return Get-FvWiresharkTool -Name 'tshark'  }
function Get-FvDumpcap { return Get-FvWiresharkTool -Name 'dumpcap' }

# ------------------------------------------------------------------------------
# Npcap capture/inject device. A GUID is machine-specific, so it must never be
# hard-coded; prefer FV_NPCAP_DEV, else derive it from the adapter GUID.
# ------------------------------------------------------------------------------
function Get-FvNpcapDevice {
    param([string]$AdapterName = $env:FV_ADAPTER)

    if ($env:FV_NPCAP_DEV) { return $env:FV_NPCAP_DEV }

    if ($AdapterName -and (Get-Command Get-NetAdapter -ErrorAction SilentlyContinue)) {
        $a = Get-NetAdapter -Name $AdapterName -ErrorAction SilentlyContinue
        if ($a -and $a.InterfaceGuid) { return "\Device\NPF_$($a.InterfaceGuid)" }
    }
    throw "Cannot determine Npcap device. Set FV_NPCAP_DEV (e.g. '\Device\NPF_{GUID}') or FV_ADAPTER. Tip: run `dumpcap -D` to list devices."
}

# ------------------------------------------------------------------------------
# Some capture scripts sniff TWO devices at once: the PHYSICAL NIC (below the
# vSwitch, where the 802.1Q tag added by the vSwitch is visible) and the VLAN
# vEthernet vNIC (above it, where frames are untagged). They are different
# devices, so they get their own resolvers rather than sharing one value.
#   FV_NPCAP_DEV_PHYS / FV_PHYS_ADAPTER  -> physical NIC
#   FV_NPCAP_DEV_VNIC / FV_VNIC_ADAPTER  -> VLAN vEthernet vNIC
# Each falls back to the generic Get-FvNpcapDevice so single-device setups and
# existing FV_NPCAP_DEV / FV_ADAPTER settings keep working unchanged.
# ------------------------------------------------------------------------------
function Get-FvNpcapDevicePhysical {
    if ($env:FV_NPCAP_DEV_PHYS) { return $env:FV_NPCAP_DEV_PHYS }
    if ($env:FV_PHYS_ADAPTER)   { return Get-FvNpcapDevice -AdapterName $env:FV_PHYS_ADAPTER }

    # Auto-detect: a physical adapter that is Up and not a Hyper-V vEthernet port.
    if (Get-Command Get-NetAdapter -ErrorAction SilentlyContinue) {
        $a = Get-NetAdapter -Physical -ErrorAction SilentlyContinue |
                Where-Object { $_.Status -eq 'Up' } |
                Sort-Object -Property ifIndex |
                Select-Object -First 1
        if ($a -and $a.InterfaceGuid) { return "\Device\NPF_$($a.InterfaceGuid)" }
    }
    return Get-FvNpcapDevice
}

function Get-FvNpcapDeviceVNic {
    if ($env:FV_NPCAP_DEV_VNIC) { return $env:FV_NPCAP_DEV_VNIC }
    if ($env:FV_VNIC_ADAPTER)   { return Get-FvNpcapDevice -AdapterName $env:FV_VNIC_ADAPTER }
    return Get-FvNpcapDevice
}

# ------------------------------------------------------------------------------
# Modem / ONT web-UI settings. The password is REQUIRED to come from the
# environment: a wrong-but-silent login was one of the original defects.
# ------------------------------------------------------------------------------
function Get-FvModemIp   { if ($env:FV_MODEM_IP)   { return $env:FV_MODEM_IP }   else { return '192.168.100.1' } }
function Get-FvModemUser { if ($env:FV_MODEM_USER) { return $env:FV_MODEM_USER } else { return 'telecomadmin' } }

function Get-FvModemPassword {
    if ($env:FV_MODEM_PW) { return $env:FV_MODEM_PW }
    throw "Modem password not set. Use: `$env:FV_MODEM_PW='<password>' (never commit it to the repo)."
}

# Huawei web UI expects the password base64-encoded in the login form body.
function Get-FvModemPasswordB64 {
    return [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes((Get-FvModemPassword)))
}

# ------------------------------------------------------------------------------
# Build an "exclude our own transmitters" display-filter clause safely.
# Omits any MAC that is unknown, so the filter can never contain a placeholder.
# ------------------------------------------------------------------------------
function Get-FvNotOursFilter {
    $parts = @()
    # Intentionally ignored: Get-FvSrcMac throws when no source MAC is known.
    # In that case we simply omit the clause rather than emit a placeholder that
    # would corrupt the tshark filter (the original redaction bug). Not an error.
    try { $parts += "eth.src!=$(Get-FvSrcMac)" } catch { Write-Debug "src MAC unknown; clause omitted" }
    $mt = Get-FvMonTrunkMac
    if ($mt) { $parts += "eth.src!=$mt" }
    if (-not $parts.Count) { return 'pppoed' }
    return ($parts -join ' && ')
}

# ------------------------------------------------------------------------------
# Print the resolved environment (safe: never prints the password).
# ------------------------------------------------------------------------------
function Show-FvConfig {
    foreach ($item in @(
        @{ n = 'src MAC';      f = { Get-FvSrcMac } },
        @{ n = 'MonTrunk MAC'; f = { $v = Get-FvMonTrunkMac; if ($v) { $v } else { '(unset)' } } },
        @{ n = 'npcap dev';    f = { Get-FvNpcapDevice } },
        @{ n = 'tshark';       f = { Get-FvTshark } },
        @{ n = 'dumpcap';      f = { Get-FvDumpcap } },
        @{ n = 'modem';        f = { "$(Get-FvModemUser)@$(Get-FvModemIp)" } },
        @{ n = 'modem pw';     f = { if ($env:FV_MODEM_PW) { '(set via FV_MODEM_PW)' } else { '(NOT set)' } } }
    )) {
        try   { Write-Output ("{0,-14}: {1}" -f $item.n, (& $item.f)) }
        catch { Write-Output ("{0,-14}: UNRESOLVED — {1}" -f $item.n, $_.Exception.Message) }
    }
}
