# nginx Reverse Proxy + TLS

A minimal, reproducible setup that stands up **nginx as a TLS-terminating reverse proxy** in front of backend app servers on Ubuntu Server, then extends it into a **load balancer**. Covers the request path, TLS handling, and firewall integration end to end.

## Roadmap

**Primary goal — integrate with an Active Directory Certificate Services (AD CS) enterprise CA.**
The self-signed cert here is a stand-in. The headline objective of this project is to replace it
with a certificate issued by an internal AD CS CA, so the reverse proxy presents a cert that is
trusted org-wide (Root CA distributed to domain-joined machines via GPO) with no browser warnings.

Planned integration:
- [ ] Generate CSR on the nginx host with a SAN (`IP` + DNS) — **done**, ready to submit.
- [ ] Stand up / confirm **Certification Authority Web Enrollment** (or use `certreq`) on the CA.
- [ ] Publish a **Web Server** (server-authentication) template for enrollment.
- [ ] Submit the CSR, issue the cert from the enterprise CA, retrieve the full chain.
- [ ] Install issued cert + chain (fullchain) on nginx; reload and verify trusted from a domain-joined client.
- [ ] Document the end-to-end CSR -> AD CS -> nginx flow in `docs/adcs-cert.md`.

This bridges the Linux reverse-proxy side of the environment with a Windows AD/PKI backend — a hybrid-windows-linux-infra
integration and demo, not a throwaway self-signed setup.

## What it covers

- **Reverse proxy**: nginx fronts an upstream backend; clients never talk to the backend directly.
- **TLS termination**: nginx terminates HTTPS on `:443` with a self-signed cert and proxies over HTTP to the upstream.
- **http -> https redirect**: `:80` issues a `301` to `:443`.
- **Forwarded headers**: `Host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto` passed upstream.
- **Load balancing**: swap in the LB config to spread traffic across 3 backends with `least_conn`.
- **Firewall**: `ufw` app profile (`Nginx Full`) opens 80/443.

## Architecture

```
                          :443 (TLS)         :8080 (HTTP)
client  --HTTPS-->  [ nginx reverse proxy ]  --HTTP-->  [ backend ]
        --HTTP-->   301 redirect to HTTPS

Load-balanced variant:
                                        /-->  backend1 :8081
client --HTTPS--> [ nginx (least_conn) ] -->  backend2 :8082
                                        \-->  backend3 :8083
```

nginx terminates client TLS, then reverse-proxies over plain HTTP to trusted upstreams.
Production hardening note: in a zero-trust network the nginx->backend hop should be
re-encrypted (`proxy_pass https://` + `proxy_ssl_verify on`) or mTLS, not plain HTTP.

## Layout

```
nginx/demo.conf                 single-backend reverse proxy + TLS
nginx/demo-loadbalanced.conf    3-backend load balancer + TLS
backend/index.html              backend page template (__BACKEND_ID__ placeholder)
scripts/setup.sh                deploy single-backend
scripts/setup-loadbalanced.sh   deploy load-balanced variant
scripts/teardown.sh             remove everything, restore default
docs/nginx-notes.md             concept reference
```

## Usage

Clone onto the Ubuntu server, then:

```bash
# single-backend reverse proxy
SERVER_NAME=10.0.0.115 ./scripts/setup.sh
curl -k https://10.0.0.115

# load-balanced variant (watch it rotate backends)
SERVER_NAME=10.0.0.115 ./scripts/setup-loadbalanced.sh
for i in $(seq 6); do curl -ks https://10.0.0.115 | grep instance; done

# clean up
./scripts/teardown.sh
```

`SERVER_NAME` defaults to `10.0.0.115`; override it for your host.

## Requirements

- Ubuntu Server with `nginx` and `openssl` installed
- `ufw` (optional; scripts open the profile if present)
- `sudo` privileges

## Notes

- The self-signed cert triggers a browser warning by design; click through for the demo.
- Certs and keys are gitignored and never committed.
