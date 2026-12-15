#!/bin/sh
set -eu

rm -f /tmp/ansible-ready
chmod 0700 /keys/private
if [ ! -s /keys/private/id_ed25519 ]; then
    ssh-keygen -q -t ed25519 -N "" -f /keys/private/id_ed25519
fi
ssh-keygen -y -f /keys/private/id_ed25519 > /keys/public/ansible.pub.tmp
chmod 0644 /keys/public/ansible.pub.tmp
mv -f /keys/public/ansible.pub.tmp /keys/public/ansible.pub

for host in app nginx; do
    ready=false
    for _ in $(seq 1 45); do
        if [ -s "/keys/public/$host.host" ]; then
            printf '%s %s\n' "$host" "$(cat "/keys/public/$host.host")" > "/keys/private/$host.known"
            if ssh -o BatchMode=yes -o ConnectTimeout=2 -o StrictHostKeyChecking=yes \
                -o "UserKnownHostsFile=/keys/private/$host.known" \
                -i /keys/private/id_ed25519 "root@$host" true 2>/dev/null; then
                ready=true
                break
            fi
        fi
        sleep 1
    done
    if [ "$ready" != true ]; then
        echo "SSH did not become ready for $host." >&2
        exit 1
    fi
done
cat /keys/private/app.known /keys/private/nginx.known > /keys/private/known_hosts

ansible-playbook site.yml
touch /tmp/ansible-ready
exec sleep infinity
