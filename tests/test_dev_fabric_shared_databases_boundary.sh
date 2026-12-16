#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
overlay="${root}/argocd/overlays/dev"
kustomize build "${overlay}" | python3 -c '
import sys, yaml
project = next((doc for doc in yaml.safe_load_all(sys.stdin)
                if doc and doc.get("apiVersion") == "argoproj.io/v1alpha1"
                and doc.get("kind") == "AppProject"
                and doc.get("metadata", {}).get("name") == "shared-databases"), None)
assert project is not None, "shared-databases AppProject absent from dev render"
spec = project["spec"]
assert spec["sourceRepos"] == ["https://github.com/charchess/vixens-fabric.git"]
assert spec["destinations"] == [{"namespace": "databases", "server": "https://kubernetes.default.svc"}]
assert spec["clusterResourceWhitelist"] == []
allowed = {(item["group"], item["kind"]) for item in spec["namespaceResourceWhitelist"]}
assert allowed == {("external-secrets.io", "ExternalSecret"), ("postgresql.cnpg.io", "Database"), ("postgresql.cnpg.io", "DatabaseRole")}
print("PASS: dev Fabric shared-databases boundary is least privilege.")
'
