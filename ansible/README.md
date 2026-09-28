# Ansible — nginx reverse proxy role

Declarative, idempotent version of the bash `setup.sh`. Same result, expressed as
desired state so it is safe to rerun and easy to parameterize.

## Layout
```
inventory.ini                         target hosts
site.yml                              playbook -> applies the role
roles/nginx_reverse_proxy/
  defaults/main.yml                   server_name, ports, cert paths
  tasks/main.yml                      install, cert, vhost, enable, firewall
  handlers/main.yml                   reload nginx (only when config changes)
  templates/demo.conf.j2              vhost, rendered from vars
  templates/index.html.j2             backend page
```

## Run
```bash
cd ansible
ansible-galaxy collection install community.general   # for the ufw module
ansible-playbook site.yml -i inventory.ini --ask-become-pass
ansible-playbook site.yml -i inventory.ini --check     # dry run, no changes
```

## Why this over the bash script
- **Idempotent by module** — cert task uses `creates:`, `file`/`template` only report
  `changed` when state actually differs. Rerun = no-op.
- **Handler pattern** — nginx reloads *only if* the vhost changed (`notify: reload nginx`).
- **Parameterized** — change `server_name`/ports in `defaults/main.yml`, not by editing config.
- **Fleet-ready** — add hosts to `inventory.ini` and it applies to all of them.
