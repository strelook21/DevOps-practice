#!/bin/sh
set -eu

archive=$1
root=/opt/spring-guide
changed=false
restart=false

if ! dpkg-query -W -f='${db:Status-Abbrev}\n' openjdk-21-jre-headless curl 2>/dev/null | grep -c '^ii' | grep -qx 2; then
    apt-get update -o Acquire::Retries=3
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends openjdk-21-jre-headless curl
    changed=true
fi

if ! id springguide >/dev/null 2>&1; then
    useradd --system --home-dir "$root" --no-create-home --shell /usr/sbin/nologin springguide
    changed=true
fi

install -d -m 0755 "$root/releases" /etc/spring-guide
temp=$(mktemp -d "$root/.deploy.XXXXXX")
trap 'rm -rf -- "$temp"' EXIT

hash=$(sha256sum "$archive" | cut -d ' ' -f 1)
release="$root/releases/$hash"
if [ ! -d "$release" ]; then
    install -d -m 0755 "$temp/release"
    tar --no-same-owner -xzf "$archive" -C "$temp/release"
    test -s "$temp/release/application.jar"
    test -x "$temp/release/tools/healthcheck.sh"
    mv -T "$temp/release" "$release"
    changed=true
fi

if [ "$(readlink "$root/current" || true)" != "$release" ]; then
    ln -s "$release" "$temp/current"
    mv -Tf "$temp/current" "$root/current"
    restart=true
fi

cat > "$temp/application.properties" <<'EOF'
server.address=0.0.0.0
server.port=8080
management.server.port=8080
management.endpoints.web.base-path=/
management.endpoints.web.exposure.include=health
management.endpoint.health.probes.enabled=false
management.endpoint.health.show-details=never
management.endpoint.health.show-components=never
EOF

if ! cmp -s "$temp/application.properties" /etc/spring-guide/application.properties; then
    install -m 0644 "$temp/application.properties" /etc/spring-guide/application.properties
    restart=true
fi

cat > "$temp/spring-guide.conf" <<'EOF'
[program:spring-guide]
command=/usr/bin/java -jar /opt/spring-guide/current/application.jar --spring.config.additional-location=file:/etc/spring-guide/
directory=/opt/spring-guide/current
user=springguide
autorestart=true
stopwaitsecs=25
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0
EOF

supervisor_config=/etc/supervisor/conf.d/spring-guide.conf
if ! cmp -s "$temp/spring-guide.conf" "$supervisor_config"; then
    install -m 0644 "$temp/spring-guide.conf" "$supervisor_config"
    supervisorctl reread
    supervisorctl update spring-guide
    changed=true
elif [ "$restart" = true ]; then
    supervisorctl restart spring-guide
    changed=true
elif ! supervisorctl status spring-guide | grep -Eq '[[:space:]](RUNNING|STARTING)[[:space:]]'; then
    supervisorctl start spring-guide
    changed=true
fi

printf 'changed=%s\n' "$changed"
