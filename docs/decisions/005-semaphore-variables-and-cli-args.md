# 005. Pass secrets and flags to Semaphore templates the safe way

- **Status**: accepted
- **Context**: on the Semaphore instance used for this project, passing `--extra-vars` through the template's CLI args made `ansible-playbook` print its help (`unrecognized arguments`), and a JSON array pasted into a single CLI-args entry was not parsed as separate arguments. Worse, when CLI args were lost, a "check" template really changed a container.
- **Decision**: secrets live in the Semaphore **Environment**; the optional reboot is a **Variable group** (`do_reboot`) attached only to the templates where a reboot is acceptable; CLI args are limited to `--check` and `--diff`, one entry each. Real update runs require a **Limit** on one host. The playbooks assert this themselves where it matters (`update-docker.yml`).
- **Consequences**: fewer moving parts in the CLI field. Always verify that a check template reports the snapshot tasks as `ok`/`skipped`, not `changed`.
