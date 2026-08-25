#!/bin/bash
# اجرای اسکریپت PowerShell (از stdin) روی ویندوز
export SSHPASS="$(awk 'NR==4{print $NF}' /root/ssh_creds.env)"
SSH_USER="$(awk 'NR==1{print $NF}' /root/ssh_creds.env)"
PSCMD="$(cat)"
# base64 encode برای جلوگیری از مشکلات escaping (UTF-16LE برای -EncodedCommand)
ENC=$(printf '%s' "$PSCMD" | iconv -f UTF-8 -t UTF-16LE | base64 -w0)
sshpass -e ssh -p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -o ConnectTimeout=20 -o PreferredAuthentications=password -o PubkeyAuthentication=no \
  -o LogLevel=ERROR "$SSH_USER@127.0.0.1" "powershell -NoProfile -EncodedCommand $ENC"
