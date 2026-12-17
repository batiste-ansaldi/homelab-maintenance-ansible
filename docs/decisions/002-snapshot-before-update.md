# 002. Take a Proxmox snapshot before updating a container

- **Status**: accepted
- **Context**: an `apt full-upgrade` can break a service. A snapshot gives a quick way back.
- **Decision**: `update-lxc.yml` deletes the previous `before-ansible-update` snapshot and creates a new one before the upgrade. One rolling snapshot per container, no history to prune.
- **Exception**: `pve_snapshot: false` for containers that cannot be snapshotted (bind mounts, raw disk on local storage). For those, rely on backups (PBS) and ZFS snapshots (sanoid), and check them with `check-backups.yml`.
- **Consequences**: only the last state before the last update can be restored. A failed snapshot stops the update of that container.
