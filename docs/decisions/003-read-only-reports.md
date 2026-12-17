# 003. Reports are read-only and tolerate unreachable machines

- **Status**: accepted
- **Context**: a status tool that can fail halfway, or change something, is not trusted and not run often.
- **Decision**: report playbooks only read. They use `ignore_unreachable: true`, and the summary shows missing data as `!!`. PBS backup age is read directly from the datastore directory on the PBS container, so no API token is needed for the check.
- **Consequences**: safe to run at any time, including from a schedule. Thresholds are variables, not code.
