# Design

## Goal

Keep a small Proxmox homelab up to date **without surprises**: know the state
before touching anything, have a way back if an update goes wrong, and see the
result in one glance.

## Two families of playbooks

| Family | Playbooks | Rule |
|---|---|---|
| Reports (read-only) | `ping`, `homelab-status`, `check-backups`, `zfs-status`, `docker-inventory` | never change anything; an unreachable machine is reported, not fatal |
| Updates | `update-lxc`, `update-hosts`, `update-docker` | dry run first, one machine at a time, a safety net before each change |

## Two-step pattern used by the reports

1. **Probe play**: runs a shell script on each machine and registers its raw
   output (`ignore_unreachable: true`, `check_mode: false` so it also works with `--check`).
2. **Summary play** on `localhost`: reads every machine's output from
   `hostvars` and renders one table. A line starting with `!!` needs attention,
   `ok` does not. A machine with no output shows up as unreachable.

This keeps SSH work parallel and the decision logic (thresholds) in one place:
`group_vars/all.example.yml`.

## Inventory model

```
lxc_debian ── node_a_lxc    LXC containers grouped by the Proxmox node that runs them
           ├─ node_b_lxc    (each host carries its `vmid`)
           └─ nas_lxc
proxmox        Proxmox hosts to update (the node that runs the runner is left out)
pbs            PBS containers, each with its `pbs_datastore` path
docker_hosts   LXC that run docker compose, each with its `compose_dir`
```

Per-node API settings (`pve_api_host`, name of the secret variable) sit in
`group_vars/<node>_lxc.yml`, **next to the playbooks**, so they are read
whatever inventory the runner passes.

## Update flow

`update-lxc.yml`
1. check free space on `/`;
2. delete the previous `before-ansible-update` snapshot, create a new one (Proxmox API, delegated to localhost);
3. `apt full-upgrade` + autoremove;
4. report updated packages, reboot flag and failed services;
5. reboot only if `do_reboot=true` and the reboot flag exists.

`update-docker.yml`
1. compare the images of the **running** containers with the compose images after a `pull`;
2. if nothing is new: stop there;
3. otherwise take the safety nets (database dump, ZFS snapshot) and recreate with `docker compose up -d`;
4. check that every service is running again.

## Not covered

Off-site copies, application-level health checks and anything outside Debian,
Proxmox VE and Docker Compose. See the decision records for the reasons behind
the current choices.
