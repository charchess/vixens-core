#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
dev_overlay="${root}/apps/04-databases/cloudnative-pg/overlays/dev"
prod_overlay="${root}/apps/04-databases/cloudnative-pg/overlays/prod"

dev_render=$(mktemp)
prod_render=$(mktemp)
trap 'rm -f "${dev_render}" "${prod_render}"' EXIT

grep -Fq 'path: /spec/ingress/0/fromEntities/-' "${dev_overlay}/kustomization.yaml"
grep -Fq 'value: host' "${dev_overlay}/kustomization.yaml"

kustomize build "${dev_overlay}" >"${dev_render}"
kustomize build "${prod_overlay}" >"${prod_render}"

cnpg_policy() {
  awk 'BEGIN { RS="---" } /kind: CiliumNetworkPolicy/ && /name: cloudnative-pg/ { print }' "$1"
}

cnpg_policy "${dev_render}" | grep -Fq '    - host'
! cnpg_policy "${prod_render}" | grep -Fq '    - host'

printf 'PASS: CNPG webhook ingress allows host only in the dev overlay.\n'
