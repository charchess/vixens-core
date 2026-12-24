#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
overlay="${root}/argocd/overlays/dev"

[[ -f "${overlay}/kustomization.yaml" ]]
[[ -f "${overlay}/bootstrap-marker.yaml" ]]

grep -Fq 'namespace: argocd' "${overlay}/kustomization.yaml"
grep -Fq 'bootstrap-marker.yaml' "${overlay}/kustomization.yaml"
grep -Fq 'name: vixens-core-dev-bootstrap' "${overlay}/bootstrap-marker.yaml"
grep -Fq 'vixens.lab/environment: dev' "${overlay}/bootstrap-marker.yaml"

kustomize build "${overlay}" >/dev/null

for retired_root in infra-root perso-root fabric-root; do
  [[ ! -e "${overlay}/apps/${retired_root}.yaml" ]]
  ! kustomize build "${overlay}" | grep -Fq "name: ${retired_root}"
done

argocd_dev="${root}/apps/00-infra/argocd/overlays/dev"
! kustomize build "${argocd_dev}" | grep -Fq 'kind: ServiceMonitor'

for excluded_app in core-nfs-storage core-synelia-csi-umi; do
  ! kustomize build "${overlay}" | grep -Fq "name: ${excluded_app}"
done
kustomize build "${overlay}" | grep -Fq 'name: core-truenas-dev-csi'
kustomize build "${overlay}" | grep -Fq 'path: apps/01-storage/truenas-csi-dev'

printf 'PASS: vixens-core dev root overlay renders with Core-only exclusions.\n'
