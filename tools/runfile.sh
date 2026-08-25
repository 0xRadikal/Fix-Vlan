#!/bin/bash
# انتقال فایل ps1 به ویندوز و اجرای آن (برای اسکریپت‌های طولانی)
# usage: ./runfile.sh local.ps1
LOCAL="$1"
BASENAME=$(basename "$LOCAL")
export SSHPASS="$(awk 'NR==4{print $NF}' /root/ssh_creds.env)"
SSH_USER="$(awk 'NR==1{print $NF}' /root/ssh_creds.env)"
SSHOPT="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o PreferredAuthentications=password -o PubkeyAuthentication=no -o LogLevel=ERROR -o ConnectTimeout=20"
sshpass -e scp -P 2222 $SSHOPT "$LOCAL" "$SSH_USER@127.0.0.1:C:/Windows/Temp/$BASENAME" >/dev/null 2>&1
sshpass -e ssh -p 2222 $SSHOPT "$SSH_USER@127.0.0.1" "powershell -NoProfile -ExecutionPolicy Bypass -File C:\\Windows\\Temp\\$BASENAME"
