#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SERVER_NAME="${SERVER_NAME:-10.0.0.115}"

echo "[*] Deploying single-backend reverse proxy for ${SERVER_NAME}"

echo "[*] Creating backend docroot"
sudo mkdir -p /var/www/backend
sudo sed "s/__BACKEND_ID__/single/" "${REPO_DIR}/backend/index.html" \
    | sudo tee /var/www/backend/index.html >/dev/null

echo "[*] Generating self-signed cert (skips if present)"
sudo mkdir -p /etc/nginx/ssl
if [ ! -f /etc/nginx/ssl/proxy.crt ]; then
    sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout /etc/nginx/ssl/proxy.key \
        -out /etc/nginx/ssl/proxy.crt \
        -subj "/CN=${SERVER_NAME}"
fi

echo "[*] Installing nginx site"
sudo cp "${REPO_DIR}/nginx/demo.conf" /etc/nginx/sites-available/demo
sudo ln -sf /etc/nginx/sites-available/demo /etc/nginx/sites-enabled/demo
sudo rm -f /etc/nginx/sites-enabled/default

echo "[*] Opening firewall"
sudo ufw allow 'Nginx Full' || true

echo "[*] Testing and reloading"
sudo nginx -t
sudo systemctl reload nginx

echo "[+] Done. Test with:  curl -k https://${SERVER_NAME}"
