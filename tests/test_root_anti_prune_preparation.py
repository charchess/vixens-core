#!/usr/bin/env python3
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[1]
PROD = ROOT / "argocd/overlays/prod"

class CoreRootAntiPrunePreparationTest(unittest.TestCase):
    def test_child_root_handoff_preserves_resources_without_detaching_or_changing_automation(self):
        for name, repo in (("fabric-prod-root", "https://github.com/charchess/vixens-fabric.git"), ("perso-prod-root", "https://github.com/charchess/vixens-perso.git")):
            source = (PROD / "apps" / f"{name}.yaml").read_text()
            self.assertIn(f"name: {name}", source)
            self.assertIn(f"repoURL: {repo}", source)
            self.assertIn("preserveResourcesOnDeletion: true", source)
            self.assertIn("automated:", source)
            self.assertIn("prune: true", source)
            self.assertIn("selfHeal: true", source)

    def test_root_render_keeps_both_current_child_roots_selected(self):
        rendered = subprocess.run(["kustomize", "build", str(PROD)], text=True, capture_output=True, check=True).stdout
        for name in ("fabric-prod-root", "perso-prod-root"):
            document = next(doc for doc in rendered.split("---\n") if f"name: {name}" in doc)
            self.assertIn("preserveResourcesOnDeletion: true", document)
            self.assertIn("automated:", document)

if __name__ == "__main__":
    unittest.main()
