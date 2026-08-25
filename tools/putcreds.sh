#!/bin/bash
export SSHPASS="$(awk 'NR==4{print $NF}' /root/ssh_creds.env)"
SSH_USER="$(awk 'NR==1{print $NF}' /root/ssh_creds.env)"
PU="$(awk 'NR==1{print $NF}' /root/pppoe_creds.env)"
PP="$(awk 'NR==2{print $NF}' /root/pppoe_creds.env)"
# ساخت فایل creds روی ویندوز از طریق stdin (نه در command line)
printf '%s\n%s\n' "$PU" "$PP" | sshpass -e ssh -p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "$SSH_USER@127.0.0.1" 'powershell -NoProfile -Command "=; =@(); Set-Content -Path C:\Windows\Temp\pc.txt -Value  -Encoding ASCII; Write-Output CREDS_WRITTEN"'
