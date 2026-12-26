#!/usr/bin/env python3
"""Tests unitaires pour scripts/update-koffice-pkgbuild.py."""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "scripts" / "update-koffice-pkgbuild.py"

SAMPLE_PKGBUILD = """# Maintainer: Kuilinga Technologies <https://kuilinga.tech>
pkgname=kuilinga-kwrite
pkgver=0.21.0
pkgrel=3
_release_tag=koffice-v0.21.0
pkgdesc='Kuilinga Write'
arch=('x86_64')
source=("kwrite-${pkgver}-linux-x86_64.tar.gz::https://github.com/Kuilinga/koffice-releases/releases/download/${_release_tag}/kwrite-${pkgver}-linux-x86_64.tar.gz")
sha256sums=('0000000000000000000000000000000000000000000000000000000000000000')
"""

VALID_SHA = "a" * 64


class TestUpdateKofficePkgbuild(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.repo_root = Path(self._tmp.name)
        pkg_dir = self.repo_root / "packages" / "kuilinga-kwrite"
        pkg_dir.mkdir(parents=True)
        self.pkgbuild = pkg_dir / "PKGBUILD"
        self.pkgbuild.write_text(SAMPLE_PKGBUILD, encoding="utf-8")

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _run(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, str(SCRIPT), "--repo-root", str(self.repo_root), *args],
            capture_output=True,
            text=True,
            check=False,
        )

    def test_valid_update_updates_pkgver_tag_sha256_and_resets_pkgrel(self) -> None:
        res = self._run(
            "--app", "kwrite",
            "--version", "0.21.1",
            "--tag", "koffice-v0.21.1",
            "--asset", "kwrite-0.21.1-linux-x86_64.tar.gz",
            "--sha256", VALID_SHA,
        )
        self.assertEqual(res.returncode, 0, msg=res.stderr)
        updated = self.pkgbuild.read_text(encoding="utf-8")
        self.assertIn("pkgver=0.21.1\n", updated)
        self.assertIn("pkgrel=1\n", updated)
        self.assertIn("_release_tag=koffice-v0.21.1\n", updated)
        self.assertIn(f"sha256sums=('{VALID_SHA}')\n", updated)

    def test_rejects_unknown_app_name(self) -> None:
        res = self._run(
            "--app", "../evil",
            "--version", "0.21.1",
            "--tag", "koffice-v0.21.1",
            "--asset", "kwrite-0.21.1-linux-x86_64.tar.gz",
            "--sha256", VALID_SHA,
        )
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("Application invalide", res.stderr)
        self.assertEqual(self.pkgbuild.read_text(encoding="utf-8"), SAMPLE_PKGBUILD)

    def test_rejects_invalid_version_or_shell_injection(self) -> None:
        res = self._run(
            "--app", "kwrite",
            "--version", "0.21.1; rm -rf /",
            "--tag", "koffice-v0.21.1",
            "--asset", "kwrite-0.21.1-linux-x86_64.tar.gz",
            "--sha256", VALID_SHA,
        )
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("Version invalide", res.stderr)
        self.assertEqual(self.pkgbuild.read_text(encoding="utf-8"), SAMPLE_PKGBUILD)

    def test_rejects_non_64_hex_sha256(self) -> None:
        res = self._run(
            "--app", "kwrite",
            "--version", "0.21.1",
            "--tag", "koffice-v0.21.1",
            "--asset", "kwrite-0.21.1-linux-x86_64.tar.gz",
            "--sha256", "not-a-valid-sha256",
        )
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("SHA256 invalide", res.stderr)
        self.assertEqual(self.pkgbuild.read_text(encoding="utf-8"), SAMPLE_PKGBUILD)

    def test_rejects_mismatched_asset_name(self) -> None:
        res = self._run(
            "--app", "kwrite",
            "--version", "0.21.1",
            "--tag", "koffice-v0.21.1",
            "--asset", "kequa-0.21.1-linux-x86_64.tar.gz",
            "--sha256", VALID_SHA,
        )
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("Asset incohérent", res.stderr)
        self.assertEqual(self.pkgbuild.read_text(encoding="utf-8"), SAMPLE_PKGBUILD)


if __name__ == "__main__":
    unittest.main()
