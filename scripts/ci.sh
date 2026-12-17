#!/usr/bin/env bash
# Local and CI checks: yamllint, ansible-lint (production profile), playbook syntax, gitleaks.
# Same script everywhere: `scripts/ci.sh` by hand, as a git pre-push hook, or from GitHub Actions.
# Needs: pip install -r ci/requirements.txt, plus gitleaks on PATH (or SKIP_GITLEAKS=1).
set -euo pipefail

# readlink -f: also works when called through the .git/hooks/pre-push symlink
root="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
fail=0
step() { printf '\n=== %s ===\n' "$1"; }
need() { command -v "$1" >/dev/null || { echo "missing tool: $1 (pip install -r ci/requirements.txt)" >&2; exit 2; }; }

need yamllint; need ansible-lint; need ansible-playbook; need ansible-galaxy

# Work on a throwaway copy where the *.example files become the real inventory and
# variables, so nothing is written to the repository and the checks see a complete setup.
work="$(mktemp -d)"
colls="$(mktemp -d)" # outside the copy, so the linters never scan third-party collections
trap 'rm -rf "$work" "$colls"' EXIT
(cd "$root" && tar --exclude=.git -cf - .) | tar -xf - -C "$work"
cp "$work/inventory/hosts.yml.example" "$work/inventory/hosts.yml"
for f in "$work"/group_vars/*.example.yml; do cp "$f" "${f/.example/}"; done
cd "$work"
export ANSIBLE_COLLECTIONS_PATH="$colls"
export ANSIBLE_DEPRECATION_WARNINGS=False

step "Install pinned collections"
ansible-galaxy collection install -r collections/requirements.yml -p "$colls" >/dev/null

step "yamllint"
yamllint . || fail=1

step "ansible-lint (production profile)"
ansible-lint --profile production -q . || fail=1

step "ansible-playbook --syntax-check"
for p in *.yml; do
  if ansible-playbook -i inventory/hosts.yml --syntax-check "$p" >/dev/null 2>&1; then
    echo "ok   $p"
  else
    echo "FAIL $p"; { ansible-playbook -i inventory/hosts.yml --syntax-check "$p" 2>&1 || true; } | tail -5; fail=1
  fi
done

step "gitleaks (working tree and git history)"
if [ "${SKIP_GITLEAKS:-0}" = "1" ]; then
  echo "skipped (SKIP_GITLEAKS=1)"
else
  need gitleaks
  gitleaks dir "$root" --redact --no-banner || fail=1
  if [ -d "$root/.git" ]; then gitleaks git "$root" --redact --no-banner || fail=1; fi
fi

echo
if [ "$fail" -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "CHECKS FAILED"; fi
exit "$fail"
