# 001. Pin `community.proxmox` to the 1.x branch

- **Status**: accepted
- **Context**: snapshots are taken with `community.proxmox.proxmox_snap`, which replaces `community.general.proxmox_snap` (removed from `community.general` 15.0.0). Version 2.x of `community.proxmox` requires `proxmoxer >= 2.3`, while Debian 13 packages `python3-proxmoxer` 2.2.0.
- **Decision**: require `community.proxmox >=1.6.0,<2.0.0` in `collections/requirements.yml`.
- **Consequences**: works with the distribution package, no `pip` on the runner. Revisit when Debian ships `proxmoxer >= 2.3`, then allow 2.x.
