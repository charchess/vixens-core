#!/usr/bin/env bash
set -euo pipefail
python3 - <<PY
import re
from pathlib import Path
def wave(path):
    m=re.search(r"argocd\.argoproj\.io/sync-wave: \"(\d+)\"",Path(path).read_text())
    assert m, path
    return int(m.group(1))
assert wave("argocd/overlays/dev/apps/truenas-dev-csi.yaml") > wave("argocd/overlays/dev/apps/kyverno.yaml")
PY
