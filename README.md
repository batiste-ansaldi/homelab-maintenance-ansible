# homelab-maintenance-ansible

**EN** · [Français](#français)

Safe and observable maintenance of a Proxmox homelab with Ansible:
**snapshot before every update**, **dry-run mode**, and **read-only reports**
on backups (Proxmox Backup Server, sanoid) and ZFS health. Designed to be run
from [Semaphore](https://semaphoreui.com/) or straight from the command line.

> Sanitized public version of playbooks used on a real homelab. Hostnames,
> addresses and paths are examples (`192.0.2.0/24` is reserved for documentation).
> **Use at your own risk**: read a playbook and run it with `--check` first.

## What it does

| Playbook | Effect | Changes things? |
|---|---|---|
| `ping.yml` | SSH + sudo + OS version on every host | no |
| `homelab-status.yml` | disk, pending updates, reboot needed, failed services, uptime; one summary table | no |
| `check-backups.yml` | age of the latest PBS backup per machine and namespace, datastore usage, sanoid snapshot freshness | no |
| `zfs-status.yml` | ZFS pools (health, usage, last scrub, errors) and SMART health of the disks | no |
| `docker-inventory.yml` | containers, images, state and compose directory | no |
| `update-lxc.yml` | Proxmox snapshot, then `apt full-upgrade`, one LXC at a time | yes |
| `update-hosts.yml` | `apt full-upgrade` of the Proxmox hosts, reboot only if the kernel changed | yes |
| `update-docker.yml` | `docker compose pull`, recreate only if an image changed, with optional DB dump and ZFS snapshot first | yes |

## Safety by design

- **Dry run first**: every updating playbook supports `--check`. `update-docker.yml` then pulls images and reports what is new without recreating anything.
- **Snapshot before update**: `update-lxc.yml` takes a Proxmox snapshot (`before-ansible-update`) before touching a container. Disable it per host with `pve_snapshot: false` (bind mounts cannot be snapshotted).
- **One machine at a time** (`serial: 1`); free-space checks before upgrading.
- **No automatic reboot** unless you set `do_reboot=true`, and only if a reboot is really needed (reboot flag or new kernel).
- **Reports never change anything** and never stop on an unreachable machine: it appears as `!!` in the summary.
- **No secrets in the repository**: API tokens come from the environment of your runner (see below). Real inventory and variables are git-ignored.

## Requirements

- `ansible-core` (written and run on 2.19; syntax-checked and linted on 2.22).
- Collection `community.proxmox` **1.x**: `ansible-galaxy collection install -r collections/requirements.yml`. Version 1.x is pinned on purpose, see [docs/decisions/001-pin-community-proxmox-1x.md](docs/decisions/001-pin-community-proxmox-1x.md).
- Python `proxmoxer` on the machine that runs Ansible (Debian: `python3-proxmoxer`).
- Target machines: Debian-based LXC and Proxmox VE hosts; SSH access with an `ansible` user that can `sudo`.
- Optional: `sanoid` and ZFS on the NAS, `smartmontools` on the hosts, Proxmox Backup Server datastores readable from the PBS containers.
- A Proxmox API token per node, with the right to create and delete snapshots.

## Quick start

```bash
git clone https://github.com/<your-account>/homelab-maintenance-ansible.git
cd homelab-maintenance-ansible
ansible-galaxy collection install -r collections/requirements.yml

# 1. Copy the examples and adapt them to your infrastructure
cp inventory/hosts.yml.example inventory/hosts.yml
for f in group_vars/*.example.yml; do cp "$f" "${f/.example/}"; done

# 2. Test connectivity (read-only)
ansible-playbook ping.yml

# 3. Read-only reports
ansible-playbook homelab-status.yml
ansible-playbook check-backups.yml

# 4. Dry run of an update, then the real thing on one host
#    secrets.yml = pve_token_user / pve_token_id / pve_token_secret,
#    an ansible-vault file kept OUTSIDE this repository
ansible-playbook update-lxc.yml --check --diff --limit ct-proxy-01 -e @secrets.yml --ask-vault-pass
ansible-playbook update-lxc.yml --limit ct-proxy-01 -e @secrets.yml --ask-vault-pass
```

Never type a real token on the command line (it ends up in your shell history):
use `ansible-vault` or your runner's secrets (Semaphore Environment).

## Variables you provide at run time

| Variable | Meaning |
|---|---|
| `pve_token_user`, `pve_token_id` | Proxmox API token owner and token name |
| `pve_token_secret` | token secret (default for every node) |
| `pve_secret_node_a` | secret of another node, referenced by `pve_secret_name` in `group_vars/node_a_lxc.yml` |
| `do_reboot` | `true` to allow a reboot after an update (default `false`) |
| `pve_validate_certs` | check the Proxmox TLS certificate (default `false`) |

Thresholds (disk, backup age, scrub age...) are in `group_vars/all.example.yml`.

## Repository layout

```
.
├── ping.yml  homelab-status.yml  check-backups.yml  zfs-status.yml  docker-inventory.yml   # read-only
├── update-lxc.yml  update-hosts.yml  update-docker.yml                                    # change things
├── inventory/hosts.yml.example        # example inventory (copy to hosts.yml)
├── group_vars/*.example.yml           # per-node and global variables (copy, drop ".example")
├── collections/requirements.yml       # pinned collection
├── docs/                              # design notes and decision records
├── .yamllint  ansible.cfg             # lint and Ansible settings
└── LICENSE                            # MIT
```

`group_vars/` sits next to the playbooks on purpose: Ansible reads it whatever
inventory your runner passes with `-i`.

## Limitations

- Debian-based LXC, Proxmox VE and Docker Compose only.
- No automatic rollback: the snapshot is taken for you, restoring it is a manual step.
- One rolling snapshot per container (the previous `before-ansible-update` is replaced).
- Off-site backups are not checked by these playbooks.
- Proxmox TLS verification is off by default (`pve_validate_certs`).
- Tested with syntax checks, `ansible-lint` (production profile), `yamllint`, secret scanning and fake-data runs of the summary tables. Not covered by automated integration tests: always dry-run on your own infrastructure first.

## Documentation

- [docs/design.md](docs/design.md): how the pieces fit together.
- [docs/ci.md](docs/ci.md): the checks (`yamllint`, `ansible-lint`, syntax, `gitleaks`) and how to run them.
- [docs/semaphore.md](docs/semaphore.md): setting up the templates in Semaphore.
- [docs/decisions/](docs/decisions/): why things are the way they are.

## License

[MIT](LICENSE).

---

## Français

Maintenance **sûre et observable** d'un homelab Proxmox avec Ansible :
**snapshot avant chaque mise à jour**, **mode simulation**, et **rapports en
lecture seule** sur les sauvegardes (Proxmox Backup Server, sanoid) et la santé
ZFS. Pensé pour [Semaphore](https://semaphoreui.com/), utilisable aussi en ligne de commande.

> Version publique assainie de playbooks utilisés sur un vrai homelab. Noms de
> machines, adresses et chemins sont des exemples (`192.0.2.0/24` est réservée
> à la documentation). **À utiliser à vos risques** : lisez un playbook et
> lancez-le d'abord avec `--check`.

### Ce que ça fait

- **Lecture seule** : `ping.yml` (SSH, sudo, OS), `homelab-status.yml` (disque, mises à jour en attente, redémarrage requis, services en échec), `check-backups.yml` (âge des sauvegardes PBS, remplissage des datastores, fraîcheur sanoid), `zfs-status.yml` (pools ZFS et santé SMART), `docker-inventory.yml` (conteneurs et images).
- **Modifie le système** : `update-lxc.yml` (snapshot Proxmox puis `apt full-upgrade`, un LXC à la fois), `update-hosts.yml` (hôtes Proxmox, redémarrage seulement si le noyau change), `update-docker.yml` (pull, recréation seulement si une image a changé, avec dump de base et snapshot ZFS en option).

### Sécurité par conception

- **Simulation d'abord** : `--check` sur tous les playbooks de mise à jour.
- **Snapshot avant mise à jour** (`pve_snapshot: false` pour les LXC en bind mount, qui ne se snapshotent pas).
- **Une machine à la fois**, avec contrôle de l'espace libre.
- **Pas de redémarrage automatique** sauf `do_reboot=true`, et seulement si c'est nécessaire.
- **Les rapports ne modifient rien** et une machine injoignable apparaît en `!!` sans arrêter le tour.
- **Aucun secret dans le dépôt** : les jetons viennent de l'environnement de votre exécuteur ; le vrai inventaire et les vraies variables sont ignorés par git.

### Prérequis

`ansible-core` (écrit et utilisé en 2.19 ; syntaxe et lint vérifiés en 2.22), collection `community.proxmox` **1.x** (épinglée, voir [docs/decisions/001-pin-community-proxmox-1x.md](docs/decisions/001-pin-community-proxmox-1x.md)), `python3-proxmoxer`, des cibles Debian et Proxmox VE accessibles en SSH avec un utilisateur `ansible` autorisé à utiliser `sudo`, et un jeton d'API Proxmox par nœud (droit de créer et supprimer des snapshots).

### Démarrage rapide

Les commandes sont identiques à celles de la section « Quick start » ci-dessus : copier `inventory/hosts.yml.example` et `group_vars/*.example.yml` sans le suffixe `.example`, puis `ansible-playbook ping.yml`, les rapports, enfin `update-lxc.yml --check --limit <machine>` avant toute mise à jour réelle. Ne saisissez jamais un vrai jeton sur un terminal partagé : utilisez les secrets de votre exécuteur.

### Limites

Debian, Proxmox VE et Docker Compose uniquement ; pas de retour arrière automatique (le snapshot est pris, la restauration reste manuelle) ; un seul snapshot « roulant » par conteneur ; copies hors site non contrôlées ; vérification TLS de Proxmox désactivée par défaut (`pve_validate_certs`) ; pas de tests d'intégration automatiques : faites toujours une simulation sur votre propre infrastructure.

### Documentation

[docs/design.md](docs/design.md) (conception), [docs/semaphore.md](docs/semaphore.md) (modèles Semaphore), [docs/ci.md](docs/ci.md) (contrôles automatiques), [docs/decisions/](docs/decisions/) (décisions).

### Licence

[MIT](LICENSE).
