#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
kustomization="$root/argocd/overlays/dev/kustomization.yaml"

if grep -E -q '^[[:space:]]*-[[:space:]]+apps/perso-dev-root\.yaml[[:space:]]*$' "$kustomization"; then
  echo 'FAIL: vixens-perso dev root must remain disabled' >&2
  exit 1
fi

grep -Fq '# - apps/perso-dev-root.yaml' "$kustomization"
echo 'PASS: vixens-perso dev root is disabled'