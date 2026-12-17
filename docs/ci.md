# Checks (CI)

One script runs everything: `scripts/ci.sh`.

| Check | Tool | What it catches |
|---|---|---|
| Style | `yamllint` (`.yamllint`) | indentation, trailing spaces, document start |
| Good practice | `ansible-lint --profile production` | unsafe shell pipes, missing names, deprecated syntax |
| Syntax | `ansible-playbook --syntax-check` | playbooks that do not even parse |
| Secrets | `gitleaks` (working tree and git history) | tokens, passwords, private keys |

The script copies the repository to a temporary directory, turns the `*.example`
files into a real inventory and variables there, and never writes to your clone.

## Run it by hand

```bash
python3 -m venv .venv && . .venv/bin/activate
pip install -r ci/requirements.txt
# gitleaks: https://github.com/gitleaks/gitleaks/releases (or SKIP_GITLEAKS=1 to skip it)
scripts/ci.sh
```

## Run it before every push (git hook)

```bash
ln -s ../../scripts/ci.sh .git/hooks/pre-push
```

A failing check blocks the push. Bypass once with `git push --no-verify`.

## GitHub Actions

`.github/workflows/ci.yml` installs the same pinned tools, installs `gitleaks`
with a SHA-256 check, and runs `scripts/ci.sh` on every push and pull request.
Versions are pinned in `ci/requirements.txt` and in the workflow; update them
on purpose and rerun the script.
