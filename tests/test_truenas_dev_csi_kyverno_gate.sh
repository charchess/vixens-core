#!/usr/bin/env bash
set -euo pipefail
python3 - <<'PY'
from pathlib import Path
p=Path('apps/01-storage/truenas-csi-dev/kyverno-admission-gate.yaml').read_text()
for token in ('argocd.argoproj.io/hook: PreSync','mutate-truenas-csi-talos-hostpath','resources: [clusterpolicies]','verbs: [get]','resourceNames: [mutate-truenas-csi-talos-hostpath]','activeDeadlineSeconds: 900'):
    assert token in p, token
for forbidden in ('verbs: [create]','verbs: [update]','verbs: [patch]','verbs: [delete]','proxmox','920'):
    assert forbidden not in p, forbidden
PY
