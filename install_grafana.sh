#!/bin/bash
set -e

echo "=== Installing Grafana ==="

# ---------------- Update & Dependencies ----------------
if [ -x "$(command -v apt-get)" ]; then
    sudo apt-get update -y
    sudo apt-get install -y software-properties-common wget gnupg
elif [ -x "$(command -v yum)" ]; then
    sudo yum update -y
    sudo yum install -y wget
else
    echo "Unsupported package manager. Exiting."
    exit 1
fi

# ---------------- Grafana Installation ----------------
if [ -x "$(command -v apt-get)" ]; then
    sudo add-apt-repository "deb https://packages.grafana.com/oss/deb stable main" -y || true
    wget -q -O - https://packages.grafana.com/gpg.key | sudo apt-key add -
    sudo apt-get update -y
    sudo apt-get install grafana -y
else
    sudo tee /etc/yum.repos.d/grafana.repo<<EOF
[grafana]
name=Grafana OSS
baseurl=https://packages.grafana.com/oss/rpm
repo_gpgcheck=1
enabled=1
gpgcheck=1
gpgkey=https://packages.grafana.com/gpg.key
EOF
    sudo yum install grafana -y
fi

sudo systemctl daemon-reload
sudo systemctl enable grafana-server
sudo systemctl start grafana-server

# ---------------- Checks ----------------
echo ""
echo "✅ Grafana installation complete!"
echo "Grafana running at: http://localhost:3000"
echo "Default login: admin / admin"
echo "-------------------------------------------"

# Optional: test Grafana server status
sudo systemctl status grafana-server --no-pager
