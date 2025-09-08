#!/bin/bash
set -e

echo "=== Installing Prometheus + Node Exporter ==="

# ---------------- Update & Dependencies ----------------
if [ -x "$(command -v apt-get)" ]; then
    sudo apt-get update -y
    sudo apt-get upgrade -y
    PKG="apt-get install -y"
elif [ -x "$(command -v yum)" ]; then
    sudo yum update -y
    PKG="yum install -y"
else
    echo "Unsupported package manager. Exiting."
    exit 1
fi

sudo $PKG wget curl tar

# ---------------- Prometheus ----------------
sudo useradd --no-create-home --shell /bin/false prometheus || true
cd /tmp
PROM_VERSION=$(curl -s https://api.github.com/repos/prometheus/prometheus/releases/latest | grep tag_name | cut -d '"' -f 4)
wget https://github.com/prometheus/prometheus/releases/download/${PROM_VERSION}/prometheus-${PROM_VERSION:1}.linux-amd64.tar.gz
tar -xvf prometheus-*.linux-amd64.tar.gz
cd prometheus-*.linux-amd64

sudo mv prometheus /usr/local/bin/
sudo mv promtool /usr/local/bin/
sudo mkdir -p /etc/prometheus /var/lib/prometheus

# Create Prometheus config with Node Exporter scrape
cat <<EOF | sudo tee /etc/prometheus/prometheus.yml
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: prometheus
    static_configs:
      - targets: ['localhost:9090']

  - job_name: node
    static_configs:
      - targets: ['localhost:9100']
EOF

sudo chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus

# Prometheus systemd service
cat <<EOF | sudo tee /etc/systemd/system/prometheus.service
[Unit]
Description=Prometheus
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \\
  --config.file=/etc/prometheus/prometheus.yml \\
  --storage.tsdb.path=/var/lib/prometheus/

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable prometheus
sudo systemctl restart prometheus

# ---------------- Node Exporter ----------------
cd /tmp
NODE_VERSION=$(curl -s https://api.github.com/repos/prometheus/node_exporter/releases/latest | grep tag_name | cut -d '"' -f 4)
wget https://github.com/prometheus/node_exporter/releases/download/${NODE_VERSION}/node_exporter-${NODE_VERSION:1}.linux-amd64.tar.gz
tar -xvf node_exporter-*.linux-amd64.tar.gz
cd node_exporter-*.linux-amd64
sudo mv node_exporter /usr/local/bin/

cat <<EOF | sudo tee /etc/systemd/system/node_exporter.service
[Unit]
Description=Node Exporter
After=network.target

[Service]
User=prometheus
ExecStart=/usr/local/bin/node_exporter

[Install]
WantedBy=default.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable node_exporter
sudo systemctl restart node_exporter

# ---------------- Checks ----------------
echo ""
echo "✅ Prometheus & Node Exporter installation complete!"
echo "Prometheus running at: http://localhost:9090"
echo "Node Exporter running at: http://localhost:9100/metrics"
echo "Prometheus data directory: /var/lib/prometheus"
echo "-------------------------------------------"

# Test scrape
echo "Checking Prometheus targets..."
curl -s http://localhost:9090/api/v1/targets | jq .
