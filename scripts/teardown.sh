#!/usr/bin/env bash
set -euo pipefail

echo "[*] Removing demo site"
sudo rm -f /etc/nginx/sites-enabled/demo /etc/nginx/sites-available/demo

echo "[*] Restoring default site if present"
if [ -f /etc/nginx/sites-available/default ]; then
    sudo ln -sf /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default
fi

echo "[*] Removing backend docroots and cert"
sudo rm -rf /var/www/backend /var/www/backend1 /var/www/backend2 /var/www/backend3
sudo rm -rf /etc/nginx/ssl/proxy.crt /etc/nginx/ssl/proxy.key

echo "[*] Testing and reloading"
sudo nginx -t
sudo systemctl reload nginx

echo "[+] Torn down."
