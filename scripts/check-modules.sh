#!/usr/bin/env bash
# Runs the checks every module must pass: fmt, validate, tflint, mocked terraform test,
# terraform-docs (README up to date) and Checkov. Same script locally and in CI.
#
# Usage: scripts/check-modules.sh [module-dir ...]   (default: every module under modules/)
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

if [ "$#" -gt 0 ]; then
  modules=("$@")
else
  # A while-read loop instead of mapfile, so this also runs on the macOS system bash (3.2).
  modules=()
  while IFS= read -r dir; do
    modules+=("$dir")
  done < <(find modules -mindepth 2 -maxdepth 2 -type d | sort)
fi

checked=()
for dir in ${modules[@]+"${modules[@]}"}; do
  if compgen -G "$dir/*.tf" >/dev/null; then
    checked+=("$dir")
  fi
done

terraform fmt -check -recursive -diff

if [ "${#checked[@]}" -eq 0 ]; then
  echo "No modules yet; only terraform fmt ran."
  exit 0
fi

tflint --init --config="$repo_root/.tflint.hcl"

for dir in ${checked[@]+"${checked[@]}"}; do
  echo "::group::$dir"
  terraform -chdir="$dir" init -backend=false -input=false -no-color >/dev/null
  terraform -chdir="$dir" validate -no-color
  tflint --chdir="$dir" --config="$repo_root/.tflint.hcl"
  if compgen -G "$dir/tests/*.tftest.hcl" >/dev/null; then
    # Mocked tests only: files named *.mock.tftest.hcl need no cloud credentials.
    # Apply-mode tests (*.apply.tftest.hcl) run in a live sandbox, not here.
    for t in "$dir"/tests/*.mock.tftest.hcl; do
      [ -e "$t" ] || continue
      terraform -chdir="$dir" test -no-color -filter="tests/$(basename "$t")"
    done
  fi
  terraform-docs --config="$repo_root/.terraform-docs.yml" --output-check "$dir"
  echo "::endgroup::"
done

checkov --directory modules --framework terraform --quiet --compact
