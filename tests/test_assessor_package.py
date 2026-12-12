"""Integration test for scripts/assessor-package."""

from __future__ import annotations

import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
OGRL_LIBRARY = REPO / "ogrl-library" / "library"
ANSWERS = REPO / "wizard" / "test" / "fixtures" / "answers.example.json"
RENDER_CONFIG = REPO / "scripts" / "render-config"
ASSESSOR = REPO / "scripts" / "assessor-package"
TEMPLATE_BUNDLE = REPO / "ogrl" / "org"


def ogrl_available() -> bool:
    return shutil.which("ogrl") is not None


def library_available() -> bool:
    return OGRL_LIBRARY.is_dir()


@unittest.skipUnless(shutil.which("node"), "node required for render-config")
@unittest.skipUnless(ogrl_available(), "ogrl not on PATH")
@unittest.skipUnless(library_available(), "ogrl-library not checked out")
class AssessorPackageIntegration(unittest.TestCase):
    def setUp(self):
        self._cfg = Path(tempfile.mkdtemp(prefix="assessor-config-"))
        self._out = Path(tempfile.mkdtemp(prefix="assessor-out-"))

    def tearDown(self):
        shutil.rmtree(self._cfg, ignore_errors=True)
        shutil.rmtree(self._out, ignore_errors=True)

    def _render_bundle(self) -> Path:
        r = subprocess.run(
            ["node", str(RENDER_CONFIG), "--answers", str(ANSWERS),
             "--out", str(self._cfg)],
            capture_output=True,
            text=True,
            cwd=REPO,
        )
        self.assertEqual(r.returncode, 0, r.stderr or r.stdout)
        bundle = self._cfg / "ogrl" / "org"
        self.assertTrue((bundle / "bundle.yaml").is_file())
        return bundle

    def _expected_files(self) -> list[Path]:
        base = self._out
        names = [
            "README.md",
            "evidence-index.md",
            "out-of-scope.md",
            "vendor-references.md",
            "disclaimers.md",
            "ssp/ssp.md",
            "ssp/ssp.json",
            "sprs/sprs.md",
            "sprs/sprs.json",
            "srm/srm.md",
            "srm/srm.csv",
            "oscal/profile.json",
            "oscal/ssp.json",
            "oscal/poam.json",
        ]
        return [base / n for n in names]

    def test_builds_package_without_placeholders(self):
        bundle = self._render_bundle()
        r = subprocess.run(
            [sys.executable, str(ASSESSOR), str(bundle), str(self._out),
             "--library", str(OGRL_LIBRARY)],
            capture_output=True,
            text=True,
            cwd=REPO,
        )
        self.assertEqual(r.returncode, 0, r.stderr or r.stdout)
        for path in self._expected_files():
            self.assertTrue(path.is_file(), f"missing {path}")
        for path in self._out.rglob("*"):
            if path.is_file() and path.suffix not in {".png", ".jpg"}:
                text = path.read_text(encoding="utf-8")
                self.assertIsNone(
                    re.search(r"\{\{", text),
                    f"placeholder in {path.relative_to(self._out)}",
                )

    def test_refuses_template_bundle(self):
        empty_out = Path(tempfile.mkdtemp(prefix="assessor-refuse-"))
        self.addCleanup(shutil.rmtree, empty_out, ignore_errors=True)
        r = subprocess.run(
            [sys.executable, str(ASSESSOR), str(TEMPLATE_BUNDLE), str(empty_out),
             "--library", str(OGRL_LIBRARY)],
            capture_output=True,
            text=True,
            cwd=REPO,
        )
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("placeholder", (r.stderr + r.stdout).lower())


if __name__ == "__main__":
    unittest.main()