#!/bin/bash
# اجرای دستور روی ویندوز مقصد از طریق reverse SSH tunnel — رمز از فایل، بدون چاپ
export SSHPASS="$(awk 'NR==4{print $NF}' /root/ssh_creds.env)"
SSH_USER="$(awk 'NR==1{print $NF}' /root/ssh_creds.env)"
sshpass -e ssh -p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -o ConnectTimeout=20 -o PreferredAuthentications=password -o PubkeyAuthentication=no \
  -o LogLevel=ERROR "$SSH_USER@127.0.0.1" "$@"
