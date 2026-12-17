# 004. One machine at a time, explicit limit, no surprise reboot

- **Status**: accepted
- **Context**: updating everything in parallel makes a failure hard to isolate and can take several services down together.
- **Decision**: update playbooks use `serial: 1`. `update-docker.yml` refuses a real run without `--limit` on a single host (check mode is allowed everywhere). Reboots happen only with `do_reboot=true` and when a reboot is actually needed (reboot flag, or a newer kernel on Proxmox hosts). On Proxmox hosts, `autoremove` is off by default and the playbook waits for the same set of LXC and VM to be running again after a reboot.
- **Consequences**: a full pass is slower, but each step is observable and a problem stops the run on one machine.
