#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
policy_dir="${root}/apps/00-infra/kyverno/base/policies"
prod_overlay="${root}/argocd/overlays/prod"
dev_overlay="${root}/argocd/overlays/dev"

policy_rendered=$(mktemp)
prod_rendered=$(mktemp)
dev_rendered=$(mktemp)
trap 'rm -f "${policy_rendered}" "${prod_rendered}" "${dev_rendered}"' EXIT

kustomize build "${policy_dir}" >"${policy_rendered}"
kustomize build "${prod_overlay}" >"${prod_rendered}"
kustomize build "${dev_overlay}" >"${dev_rendered}"

grep -Fq 'name: mutate-truenas-csi-talos-hostpath' "${policy_rendered}"
grep -Fq -- '- synelia-prod-csi-node' "${policy_rendered}"
grep -Fq -- '- synelia-prod-csi' "${policy_rendered}"
grep -Fq -- '- truenas-dev-csi-node' "${policy_rendered}"
grep -Fq -- '- truenas-dev-csi' "${policy_rendered}"
grep -Fq 'value: iscsi-dir' "${policy_rendered}"
grep -Fq 'patchesJson6902:' "${policy_rendered}"
grep -Fq -- 'op: remove' "${policy_rendered}"
grep -Fq 'path: /spec/template/spec/volumes/{{elementIndex}}/hostPath/type' "${policy_rendered}"
if grep -Fq 'type: ""' "${policy_rendered}"; then
  echo 'FAIL: empty hostPath.type does not remove the chart field on admission' >&2
  exit 1
fi
grep -Fq 'vixens.io/talos-hostpath-policy: "v2"' "$root/apps/01-storage/truenas-csi-dev/values.yaml"

grep -Fq 'name: core-synelia-prod-csi' "${prod_rendered}"
grep -Fq '.spec.template.spec.volumes[] | select(.name == "iscsi-dir")' "${prod_rendered}"
grep -Fq 'RespectIgnoreDifferences=true' "${prod_rendered}"
grep -Fq 'name: core-truenas-dev-csi' "${dev_rendered}"
grep -Fq '.spec.template.spec.volumes[] | select(.name == "iscsi-dir")' "${dev_rendered}"
grep -Fq 'RespectIgnoreDifferences=true' "${dev_rendered}"
grep -Fq 'name: core-kyverno' "${dev_rendered}"
grep -Fq 'path: apps/00-infra/kyverno/base/policies' "${dev_rendered}"
grep -Fq 'group: kyverno.io' "${dev_rendered}"

printf 'PASS: TrueNAS CSI hostPath mutation is scoped and Argo-aware.\n'