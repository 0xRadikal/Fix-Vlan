#!/bin/bash
# ==============================================================================
#  putcreds.sh — copy the PPPoE credentials to the Windows host via stdin only
# ==============================================================================
#  The credentials are piped over the SSH channel and read from stdin by
#  PowerShell, so they never appear in an argv/command line (which would be
#  visible in the process list on either host) and never land in a shell history.
#
#  NOTE: the previously published version of this file was damaged by the
#  secret-scrubbing pass — the PowerShell variable names were stripped, leaving
#      "=; =@(); Set-Content -Path ... -Value  -Encoding ASCII"
#  which is not valid PowerShell ("An expression was expected after '('") so the
#  script could never write the credential file. It is reconstructed here.
#
#  Inputs (files, never committed — see .gitignore):
#    /root/ssh_creds.env    line1 = <label> <ssh user>   line4 = <label> <ssh pass>
#    /root/pppoe_creds.env  line1 = <label> <pppoe user> line2 = <label> <pppoe pass>
#  Override paths with SSH_CREDS_FILE / PPPOE_CREDS_FILE.
#
#  Result on the Windows host: C:\Windows\Temp\pc.txt
#      line 1 = PPPoE username
#      line 2 = PPPoE password
# ==============================================================================
set -o pipefail

SSH_CREDS_FILE="${SSH_CREDS_FILE:-/root/ssh_creds.env}"
PPPOE_CREDS_FILE="${PPPOE_CREDS_FILE:-/root/pppoe_creds.env}"
SSH_PORT="${SSH_PORT:-2222}"
SSH_HOST="${SSH_HOST:-127.0.0.1}"
REMOTE_PATH="${REMOTE_PATH:-C:\\Windows\\Temp\\pc.txt}"

for f in "$SSH_CREDS_FILE" "$PPPOE_CREDS_FILE"; do
  if [ ! -r "$f" ]; then
    echo "ERROR: cannot read credentials file: $f" >&2
    exit 1
  fi
done

SSH_USER="$(awk 'NR==1{print $NF}' "$SSH_CREDS_FILE")"
SSHPASS="$(awk 'NR==4{print $NF}'  "$SSH_CREDS_FILE")"
PU="$(awk 'NR==1{print $NF}' "$PPPOE_CREDS_FILE")"
PP="$(awk 'NR==2{print $NF}' "$PPPOE_CREDS_FILE")"
export SSHPASS

# Fail loudly rather than silently writing an empty/partial credential file.
if [ -z "$SSH_USER" ] || [ -z "$SSHPASS" ]; then
  echo "ERROR: SSH user/password not found in $SSH_CREDS_FILE (expected on lines 1 and 4)" >&2
  exit 1
fi
if [ -z "$PU" ] || [ -z "$PP" ]; then
  echo "ERROR: PPPoE user/password not found in $PPPOE_CREDS_FILE (expected on lines 1 and 2)" >&2
  exit 1
fi

if ! command -v sshpass >/dev/null 2>&1; then
  echo "ERROR: sshpass is not installed" >&2
  exit 1
fi

# Read exactly two lines from stdin on the Windows side and write them as ASCII.
# $u/$p stay inside the remote PowerShell process; nothing is echoed back.
REMOTE_PS='$u = [Console]::In.ReadLine(); $p = [Console]::In.ReadLine(); if (-not $u -or -not $p) { Write-Output "CREDS_MISSING"; exit 1 }; Set-Content -Path '"'$REMOTE_PATH'"' -Value @($u, $p) -Encoding ASCII; Write-Output "CREDS_WRITTEN"'

printf '%s\n%s\n' "$PU" "$PP" | sshpass -e ssh \
  -p "$SSH_PORT" \
  -o StrictHostKeyChecking=no \
  -o UserKnownHostsFile=/dev/null \
  -o PreferredAuthentications=password \
  -o PubkeyAuthentication=no \
  -o ConnectTimeout=20 \
  -o LogLevel=ERROR \
  "$SSH_USER@$SSH_HOST" \
  "powershell -NoProfile -Command \"$REMOTE_PS\""
rc=$?

# Scrub the credentials from this shell's environment.
unset SSHPASS PU PP
exit $rc
