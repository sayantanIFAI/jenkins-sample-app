#!/bin/bash
# Run once on a FRESH Oracle Ubuntu 24.04 VM:  sudo bash setup-server.sh
# Not for a server that already hosts other sites or containers.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo"; exit 1; }
export DEBIAN_FRONTEND=noninteractive
HERE="$(cd "$(dirname "$0")" && pwd)"

apt-get update
apt-get upgrade -y
apt-get install -y git curl wget nano ca-certificates nginx fontconfig openjdk-21-jre iptables-persistent

# OS firewall: add only what is missing, never flush Oracle's rules.
changed=0
for port in 80 443; do
    if ! iptables -C INPUT -p tcp --dport "$port" -j ACCEPT 2>/dev/null; then
        iptables -I INPUT 1 -p tcp --dport "$port" -j ACCEPT
        changed=1
    fi
done
if [ "$changed" -eq 1 ]; then netfilter-persistent save; fi

# Jenkins: the localhost-only setting is in place BEFORE the first start.
install -m 0755 -d /etc/apt/keyrings /etc/systemd/system/jenkins.service.d
printf '[Service]\nEnvironment="JENKINS_LISTEN_ADDRESS=127.0.0.1"\n' \
    > /etc/systemd/system/jenkins.service.d/override.conf
wget -O /etc/apt/keyrings/jenkins-keyring.asc https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
    > /etc/apt/sources.list.d/jenkins.list

# Docker
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

apt-get update
apt-get install -y jenkins docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl daemon-reload
systemctl enable --now docker
usermod -aG docker jenkins
systemctl enable jenkins
systemctl restart jenkins

# Nginx
install -m 0644 "$HERE/nginx-myapp.conf" /etc/nginx/sites-available/myapp
ln -sfn /etc/nginx/sites-available/myapp /etc/nginx/sites-enabled/myapp
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl enable nginx
systemctl restart nginx

# Checks
docker run --rm hello-world >/dev/null
sudo -u jenkins docker ps >/dev/null
for _ in $(seq 1 60); do
    ss -ltn | grep -q ':8080 ' && break
    sleep 2
done
listen=$(ss -ltn | grep ':8080 ' || true)
[ -n "$listen" ] || { echo "FAIL: Jenkins is not listening on 8080"; exit 1; }
if echo "$listen" | grep -vq '127\.0\.0\.1'; then
    echo "FAIL: Jenkins is not limited to localhost:"; echo "$listen"; exit 1
fi
echo "Setup complete. Jenkins first password:"
echo "  sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
