#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
values="${root}/apps/01-storage/synelia-csi/dev/values.yaml"
app="${root}/argocd/overlays/dev/apps/synelia-dev-csi.yaml"
policy="${root}/apps/01-storage/synelia-csi/dev/networkpolicy.yaml"
secret="${root}/apps/01-storage/synelia-csi/dev/externalsecret.yaml"
openbao_dev="${root}/apps/00-infra/openbao/overlays/dev/kustomization.yaml"
for f in "$values" "$app" "$policy" "$secret" "$openbao_dev"; do [[ -f "$f" ]]; done
grep -Fqx 'driverName: synelia.dev.csi.truenas.io' "$values"
grep -Fqx '  url: wss://openbao.dev.truxonline.com:8443/api/current' "$values"
grep -Fqx '  nfsServer: 192.168.111.20' "$values"
grep -Fqx '  iscsiPortal: "192.168.111.20:3260"' "$values"
grep -Fqx '  insecureSkipTLS: false' "$values"
grep -Fqx '    vixens.io/talos-hostpath-policy: "v2"' "$values"
! grep -Eqi 'insecure(skip)?tls:[[:space:]]*true|vixens/prod/' "$values" "$app" "$policy" "$secret"
for c in storage-rwx-retain storage-rwx-delete storage-rwo-retain storage-rwo-sparse-retain storage-rwo-delete storage-rwo-xfs-retain storage-rwo-xfs-delete; do grep -Fq "name: ${c}" "$values"; done
grep -Fq 'name: storage-rwo-sparse-retain' "$values"
grep -Fq 'sparse: "true"' "$values"
grep -Fq '192.168.208.220/32' "$policy"
grep -Fq '192.168.111.20/32' "$policy"
grep -Fq 'key: vixens/dev/apps/01-storage/synelia-csi/api' "$secret"
grep -Fq 'name: core-synelia-dev-csi' "$app"
grep -Fqx '        value: https://openbao.dev.truxonline.com' "$openbao_dev"
! grep -Fq 'https://openbao.truxonline.com' "$openbao_dev"
printf 'PASS: development TrueNAS CSI contract is strict and scoped.\n'
