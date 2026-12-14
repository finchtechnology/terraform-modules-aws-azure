#!/usr/bin/env bash
# Runs the apply-mode tests (tests/*.apply.tftest.hcl) for one cloud's modules. They deploy real
# resources into the live sandbox and destroy them at the end of each file. Only one sandbox can be
# live at a time, so run one cloud per session.
#
# Usage: scripts/apply-tests.sh aws|azure [module-dir ...]
#   aws:   AWS credentials for the sandbox (the apply role in CI, or your sandbox keys locally)
#   azure: az login, ARM_SUBSCRIPTION_ID, and TF_VAR_resource_group_name (the sandbox resource group)
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

cloud="${1:-}"
case "$cloud" in
  aws | azure) shift ;;
  *)
    echo "usage: $0 aws|azure [module-dir ...]" >&2
    exit 2
    ;;
esac

if [ "$cloud" = azure ] && [ -z "${TF_VAR_resource_group_name:-}" ]; then
  echo "Set TF_VAR_resource_group_name to the sandbox resource group." >&2
  exit 2
fi

if [ "$#" -gt 0 ]; then
  modules=("$@")
else
  # A while-read loop instead of mapfile, so this also runs on the macOS system bash (3.2).
  modules=()
  while IFS= read -r dir; do
    modules+=("$dir")
  done < <(find "modules/$cloud" -mindepth 1 -maxdepth 1 -type d | sort)
fi

ran=0
for dir in ${modules[@]+"${modules[@]}"}; do
  for t in "$dir"/tests/*.apply.tftest.hcl; do
    [ -e "$t" ] || continue
    echo "::group::$t"
    terraform -chdir="$dir" init -backend=false -input=false -no-color >/dev/null
    terraform -chdir="$dir" test -no-color -filter="tests/$(basename "$t")"
    echo "::endgroup::"
    ran=$((ran + 1))
  done
done

echo "Ran $ran apply-mode test file(s) for $cloud."
