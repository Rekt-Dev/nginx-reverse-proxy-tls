# nginx — Concepts & Reference

## What it is
Async, event-driven reverse proxy + web server. Master process (root, binds ports)
+ worker processes (drop to `www-data`, handle requests on a non-blocking event loop).
Beats thread-per-connection servers under load — solves the C10k problem.

## Request flow
client -> nginx (`listen` 80/443) -> match `server` block by Host/SNI
-> match `location` by URI -> serve file (`root`) or proxy (`proxy_pass`).

## Proxy taxonomy
- **Forward proxy** — sits in front of the *client*; hides who is asking.
- **Reverse proxy** — sits in front of the *server*; hides the backend. nginx is always this.
- **Load balancer** — a reverse proxy with *multiple* backends (`upstream` block).
  Algorithms: round-robin (default), `least_conn`, `ip_hash` (sticky).
- **NAT is not a proxy** — NAT rewrites IP/port headers at L3/L4 and forwards packets;
  a proxy terminates the connection at L7 and opens a new one. NAT forwards, proxy terminates.

## TLS handling
1. **Terminate** — decrypt at nginx, plain HTTP to backend. Convenient, not zero-trust safe.
2. **Re-encrypt / bridge** — `proxy_pass https://` + `proxy_ssl_verify on`. Encrypts the internal hop.
3. **Passthrough** — `stream {}` + `ssl_preread`; backend owns TLS. True end-to-end,
   but loses L7 features (caching, header/path rewrites).

**Zero trust:** do not treat the internal LAN as trusted — most breaches move east-west.
Terminate client TLS but re-encrypt to backends (ideally mTLS) + default-deny network policy.
Encryption and identity per-hop, not per-perimeter.

## SNI
Server Name Indication: the hostname in the *cleartext* TLS ClientHello (before decryption),
so one IP can host many HTTPS sites. `ssl_preread` reads it to route by SNI without decrypting.
SNI leaks which site you visit -> ECH (Encrypted Client Hello) fixes that; firewalls filter on it.

## Files (Ubuntu)
```
/etc/nginx/nginx.conf              main config, includes the rest
/etc/nginx/sites-available/        write vhosts here
/etc/nginx/sites-enabled/          symlinks to active vhosts
/var/log/nginx/{access,error}.log  logs
/var/www/html                      default docroot
```

## Config contexts
`main -> events -> http -> server -> location`

## Commands
```bash
nginx -t                        # test config BEFORE reload — always
sudo systemctl reload nginx     # graceful: new workers, drains old, zero dropped conns
sudo systemctl restart nginx    # full restart, drops connections
sudo ss -tlnp | grep nginx      # confirm listening ports
tail -f /var/log/nginx/error.log
sudo ufw allow 'Nginx Full'     # open 80 + 443
```

## Error codes
- **502** backend down / unreachable
- **504** backend timeout
- **413** request body too large (`client_max_body_size`)

## Common gotchas
- **root vs alias** — `root` appends the full URI; `alias` replaces the matched location part.
- **location priority** — `=` exact > `^~` prefix > `~`/`~*` regex > plain prefix.
- **reload vs restart** — reload keeps existing connections alive.
- **worker_processes auto** x **worker_connections** = max concurrency.
