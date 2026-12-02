#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SERVER_NAME="${SERVER_NAME:-10.0.0.115}"

echo "[*] Deploying load-balanced (3-backend) reverse proxy for ${SERVER_NAME}"

echo "[*] Creating 3 backend docroots with distinct IDs"
for i in 1 2 3; do
    sudo mkdir -p "/var/www/backend${i}"
    sudo sed "s/__BACKEND_ID__/backend-${i}/" "${REPO_DIR}/backend/index.html" \
        | sudo tee "/var/www/backend${i}/index.html" >/dev/null
done

echo "[*] Generating self-signed cert (skips if present)"
sudo mkdir -p /etc/nginx/ssl
if [ ! -f /etc/nginx/ssl/proxy.crt ]; then
    sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout /etc/nginx/ssl/proxy.key \
        -out /etc/nginx/ssl/proxy.crt \
        -subj "/CN=${SERVER_NAME}"
fi

echo "[*] Installing load-balanced nginx site"
sudo cp "${REPO_DIR}/nginx/demo-loadbalanced.conf" /etc/nginx/sites-available/demo
sudo ln -sf /etc/nginx/sites-available/demo /etc/nginx/sites-enabled/demo
sudo rm -f /etc/nginx/sites-enabled/default

echo "[*] Opening firewall"
sudo ufw allow 'Nginx Full' || true

echo "[*] Testing and reloading"
sudo nginx -t
sudo systemctl reload nginx

echo "[+] Done. Watch the load balancer rotate backends:"
echo "    for i in \$(seq 6); do curl -ks https://${SERVER_NAME} | grep instance; done"
