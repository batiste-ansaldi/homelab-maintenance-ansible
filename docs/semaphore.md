# Using the playbooks from Semaphore

[Semaphore](https://semaphoreui.com/) runs Ansible playbooks from a web UI and
holds the secrets, so they never appear in this repository.

## Building blocks

- **Repository**: this repository (or your private copy).
- **Key store**: the SSH key of the `ansible` user on the targets.
- **Inventory**: your `inventory/hosts.yml` (or a file inventory in the repo).
- **Environment**: JSON/extra variables holding the secrets: `pve_token_user`, `pve_token_id`, `pve_token_secret`, and one secret per node that needs its own (for example `pve_secret_node_a`). Mark the secret ones as secret.
- **Variable group** (or extra variables): `do_reboot`. Keep a separate group with `do_reboot: true` that you attach only to the templates where a reboot is acceptable.

## Suggested task templates

| Template | Playbook | Notes |
|---|---|---|
| Connection test | `ping.yml` | read-only |
| Homelab status | `homelab-status.yml` | read-only, run often |
| Check backups | `check-backups.yml` | read-only, daily is enough |
| ZFS status | `zfs-status.yml` | read-only |
| Docker inventory | `docker-inventory.yml` | read-only |
| Update LXC (check) | `update-lxc.yml` | tick **Dry run** |
| Update LXC | `update-lxc.yml` | needs the Environment secrets |
| Update hosts (check) / Update hosts | `update-hosts.yml` | reboot only if the kernel changed and `do_reboot=true` |
| Update Docker (check) / Update Docker | `update-docker.yml` | the real run **requires** the Limit field (one host) |

## Golden rule

Run the **check** template first, read the result, then run the real one with
a **Limit** on a single host. Only widen the scope once you trust the output.

## Running without Semaphore

The same playbooks work with `ansible-playbook`. Pass the secrets with
`-e @secrets.yml` (an `ansible-vault` file outside the repository) rather than
on the command line.
