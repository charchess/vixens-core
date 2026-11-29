#!/usr/bin/env python3
from pathlib import Path
import re
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[1]
PROD = ROOT / "argocd/overlays/prod"
ROOT_NAMES = {"fabric-prod-root", "perso-prod-root"}
KEY = re.compile(r"^(?P<indent> *)(?P<key>[A-Za-z][A-Za-z0-9]*):(?P<value>.*)$")


def rendered_documents():
    rendered = subprocess.run(
        ["kustomize", "build", str(PROD)],
        text=True,
        capture_output=True,
        check=True,
    ).stdout
    return [document for document in rendered.split("---\n") if document.strip()]


def metadata_name(document):
    match = re.search(r"^metadata:\n(?:^  .*\n)*?^  name: (?P<name>[^\n]+)$", document, re.MULTILINE)
    return match.group("name") if match else None


def paths_for_key(document, expected_key):
    stack = []
    paths = []
    for line in document.splitlines():
        match = KEY.match(line)
        if not match:
            continue
        indent = len(match.group("indent"))
        while stack and stack[-1][0] >= indent:
            stack.pop()
        key = match.group("key")
        path = tuple(item[1] for item in stack) + (key,)
        if key == expected_key:
            paths.append(path)
        if not match.group("value").strip():
            stack.append((indent, key))
    return paths


class CoreProductionArgoSchemaTest(unittest.TestCase):
    def test_direct_applications_never_render_preserve_resources_on_deletion(self):
        applications = [
            document
            for document in rendered_documents()
            if re.search(r"^kind: Application$", document, re.MULTILINE)
        ]
        self.assertEqual(
            {metadata_name(document) for document in applications} & ROOT_NAMES,
            ROOT_NAMES,
        )
        for application in applications:
            self.assertEqual(
                paths_for_key(application, "preserveResourcesOnDeletion"),
                [],
                metadata_name(application),
            )

    def test_applicationsets_may_only_render_the_field_in_spec_sync_policy(self):
        for document in rendered_documents():
            if not re.search(r"^kind: ApplicationSet$", document, re.MULTILINE):
                continue
            self.assertEqual(
                paths_for_key(document, "preserveResourcesOnDeletion"),
                [("spec", "syncPolicy", "preserveResourcesOnDeletion")] * len(
                    paths_for_key(document, "preserveResourcesOnDeletion")
                ),
                metadata_name(document),
            )


if __name__ == "__main__":
    unittest.main()
