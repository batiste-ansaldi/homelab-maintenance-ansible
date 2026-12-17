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
| Update LXC (check) | `update-lxc.yml` | CLI args `--check` and `--diff`, Limit = one LXC |
| Update LXC | `update-lxc.yml` | needs the Environment secrets |
| Update hosts (check) / Update hosts | `update-hosts.yml` | check template with `--check --diff`; reboot only if the kernel changed and `do_reboot=true` |
| Update Docker (check) / Update Docker | `update-docker.yml` | check template with `--check --diff`; the real run **requires** the Limit field (one host) |

## Pitfalls seen in practice

- **CLI args: one bullet per argument.** Enter `--check`, then `--diff` as two separate entries, never the JSON array `["--check","--diff"]` in a single entry.
- **Never pass variables through CLI args** (`--extra-vars`): it produced an `unrecognized arguments` error on the Semaphore used for this project. Use the Environment or a Variable group instead (see below for the reboot).
- **Retype the playbook path by hand.** Pasting it in the "Path to playbook file" field can add a stray `{}` (`the playbook: {} ping.yml could not be found`).
- **Check the check.** Before trusting an "Update LXC (check)" template, look at the snapshot tasks: they must show `ok`/`skipped`, not `changed`. If the CLI args get lost, the "check" template really updates the container.
- **Limit may be ignored.** A task's Limit is applied only if the template allows overriding it (`allow_override_limit`).
- **Tabs in the inventory** give `Tabs are usually invalid in YAML` / `No inventory was parsed`: indent with spaces.
- **`snapshot feature is not available`**: the container uses a bind mount or a raw disk on `local` storage: set `pve_snapshot: false` for that host.
- **`401 Unauthorized` from the Proxmox API**: the secret of another node was sent. Check that `pve_secret_name` is set for the host or its group.
- A template that behaves strangely: recreate it by **duplicating** one that works.
- Failed `zfs-mount`/`zfs-share`/`zfs-zed` units inside an unprivileged LXC are harmless (no ZFS there); they are listed in `ignored_failed_services`.

## Golden rule

Run the **check** template first, read the result, then run the real one with
a **Limit** on a single host. Only widen the scope once you trust the output.

## Running without Semaphore

The same playbooks work with `ansible-playbook`. Pass the secrets with
`-e @secrets.yml` (an `ansible-vault` file outside the repository) rather than
on the command line.
