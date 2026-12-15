#!/bin/sh
set -eu

case "$NODE_NAME" in
    app|nginx) ;;
    *) echo "Set NODE_NAME to app or nginx." >&2; exit 1 ;;
esac

for _ in $(seq 1 60); do
    [ ! -s /keys/public/ansible.pub ] || break
    sleep 1
done
test -s /keys/public/ansible.pub

install -d -m 0700 /root/.ssh
install -d -m 0755 /run/sshd
install -m 0600 /keys/public/ansible.pub /root/.ssh/authorized_keys
ssh-keygen -A
install -m 0644 /etc/ssh/ssh_host_ed25519_key.pub "/keys/public/$NODE_NAME.host.tmp"
mv -f "/keys/public/$NODE_NAME.host.tmp" "/keys/public/$NODE_NAME.host"

exec supervisord -n -c /etc/supervisor/supervisord.conf
