# ==============================================================================
#  do_reboot.ps1 — reboot the ONT via its web UI  ***STATE-CHANGING***
# ==============================================================================
#  This is the only tool in the repository that interrupts service: the ONT drops
#  the PON link and every LAN port for roughly 1-2 minutes. The original version
#  rebooted immediately on execution with no prompt and no dry-run, so a stray
#  invocation (or a shell-history recall) took the line down without warning.
#
#  It now REQUIRES an explicit confirmation:
#      .\do_reboot.ps1 -WhatIf     # show what would happen, change nothing
#      .\do_reboot.ps1             # prompts for confirmation
#      .\do_reboot.ps1 -Force      # no prompt (for unattended use)
#
#  It also no longer swallows errors: each HTTP step is checked, so a failed
#  login cannot be mistaken for a successful reboot.
# ==============================================================================
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [switch]$Force,
    # Restore the vSwitch vNIC to untagged first so the web UI stays reachable
    # after the ONT comes back up.
    [string]$VmAdapterName = 'PPPoE-VLAN827',
    [switch]$SkipUntag
)

. "$PSScriptRoot\fvconfig.ps1"
$ErrorActionPreference = 'Stop'

$modemIp = Get-FvModemIp
$base    = "http://$modemIp"
$target  = "ONT $modemIp"

# ------------------------------------------------------------------------------
# Confirmation gate. -Force implies "yes"; -WhatIf short-circuits before any
# change is made (including the VLAN untag).
# ------------------------------------------------------------------------------
if ($Force) { $ConfirmPreference = 'None' }

if (-not $PSCmdlet.ShouldProcess($target, 'REBOOT (drops the PON link and all LAN ports for 1-2 minutes)')) {
    Write-Output "REBOOT_CANCELLED (no changes were made)"
    return
}

try {
    if (-not $SkipUntag) {
        # Best-effort: only meaningful on a Hyper-V host, so a missing cmdlet or
        # adapter must not abort the reboot itself.
        if (Get-Command Set-VMNetworkAdapterVlan -ErrorAction SilentlyContinue) {
            try {
                Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName $VmAdapterName -Untagged -ErrorAction Stop | Out-Null
                Write-Output "vNIC '$VmAdapterName' set to untagged (panel reachable after boot)"
                Start-Sleep 2
            } catch {
                Write-Output ("WARN: could not untag '$VmAdapterName': " + $_.Exception.Message)
            }
        } else {
            Write-Output "WARN: Set-VMNetworkAdapterVlan unavailable (not a Hyper-V host?) — skipping untag"
        }
    }

    # --- session + login -------------------------------------------------------
    $s = $null
    $null = Invoke-WebRequest -Uri "$base/" -UseBasicParsing -SessionVariable s -TimeoutSec 12

    $cnt = (Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content.Trim() -replace '[^0-9A-Fa-f]', ''
    if (-not $cnt) { throw "Could not read a CSRF token from $base/asp/GetRandCount.asp" }

    $s.Cookies.Add((New-Object System.Net.Cookie("Cookie", "body:Language:english:id=-1", "/", $modemIp)))

    $body = "UserName=$(Get-FvModemUser)&PassWord=$(Get-FvModemPasswordB64)&x.X_HW_Token=$cnt"
    $login = Invoke-WebRequest -Uri "$base/login.cgi" -Method POST -Body $body -WebSession $s -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 3

    # A wrong password returns HTTP 200 with an error page, so verify explicitly
    # instead of assuming the POST succeeded.
    if ($login.Content -match 'errorMessage|Wrong|invalid|failed') {
        throw "Login appears to have FAILED (check FV_MODEM_USER / FV_MODEM_PW). No reboot was issued."
    }

    # --- fresh token for the state-changing call -------------------------------
    $tok = (Invoke-WebRequest -Uri "$base/asp/GetRandCount.asp" -WebSession $s -UseBasicParsing -TimeoutSec 10).Content.Trim() -replace '[^0-9A-Fa-f]', ''
    if (-not $tok) { throw "Could not obtain a reboot token — aborting (no reboot issued)." }
    Write-Output ("reboot token len=" + $tok.Length)

    $rbUri  = "$base/set.cgi?x=InternetGatewayDevice.X_HW_DEBUG.SMP.DM.ResetBoard&RequestFile=html/ssmp/reset/reset.asp"
    $rbBody = "x.X_HW_Token=$tok"

    try {
        $r = Invoke-WebRequest -Uri $rbUri -Method POST -Body $rbBody -WebSession $s -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 2
        Write-Output ("reboot POST http=" + $r.StatusCode)
    } catch {
        # The ONT usually drops the connection mid-response as it reboots, so a
        # transport-level error here is expected and not a failure.
        Write-Output ("reboot POST resp (connection loss is normal): " + $_.Exception.Message)
    }

    Write-Output "REBOOT_ISSUED — the ONT will be unreachable for roughly 1-2 minutes."
} catch {
    Write-Output ("REBOOT_ABORTED: " + $_.Exception.Message)
    exit 1
}
