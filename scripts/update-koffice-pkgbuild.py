#!/usr/bin/env python3
"""Met à jour de façon sûre pkgver, _release_tag, pkgrel et sha256sums d'un PKGBUILD KOffice."""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ALLOWED_APPS = frozenset({"kwrite", "kequa", "kprez"})
VERSION_RE = re.compile(r"^[0-9]+\.[0-9]+\.[0-9]+$")
TAG_RE = re.compile(r"^[A-Za-z0-9._-]+$")
SHA256_RE = re.compile(r"^[0-9a-f]{64}$")


def replace_exact(content: str, pattern: str, replacement: str, field: str) -> str:
    updated, count = re.subn(pattern, replacement, content, count=1, flags=re.MULTILINE)
    if count != 1:
        raise ValueError(f"Champ {field} introuvable dans le PKGBUILD")
    return updated


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo-root", type=Path, default=Path(__file__).resolve().parent.parent)
    parser.add_argument("--app", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--tag", required=True)
    parser.add_argument("--asset", required=True)
    parser.add_argument("--sha256", required=True)
    args = parser.parse_args()

    app = args.app.strip()
    version = args.version.strip()
    tag = args.tag.strip()
    asset = args.asset.strip()
    sha256 = args.sha256.strip().lower()

    if app not in ALLOWED_APPS:
        print(f"Erreur: Application invalide '{app}' (autorisées: {sorted(ALLOWED_APPS)})", file=sys.stderr)
        return 1
    if not VERSION_RE.fullmatch(version):
        print(f"Erreur: Version invalide '{version}' (attendu X.Y.Z)", file=sys.stderr)
        return 1
    if not TAG_RE.fullmatch(tag):
        print(f"Erreur: Tag invalide '{tag}'", file=sys.stderr)
        return 1
    if not SHA256_RE.fullmatch(sha256):
        print(f"Erreur: SHA256 invalide '{sha256}' (attendu 64 hex)", file=sys.stderr)
        return 1

    expected_asset = f"{app}-{version}-linux-x86_64.tar.gz"
    if asset != expected_asset:
        print(
            f"Erreur: Asset incohérent '{asset}' (attendu '{expected_asset}')",
            file=sys.stderr,
        )
        return 1

    packages_dir = (args.repo_root / "packages").resolve()
    pkgbuild = (packages_dir / f"kuilinga-{app}" / "PKGBUILD").resolve()
    if packages_dir not in pkgbuild.parents:
        print("Erreur: chemin PKGBUILD hors de packages/", file=sys.stderr)
        return 1
    if not pkgbuild.is_file():
        print(f"Erreur: PKGBUILD introuvable : {pkgbuild}", file=sys.stderr)
        return 1

    content = pkgbuild.read_text(encoding="utf-8")
    try:
        content = replace_exact(content, r"^pkgver=.*$", f"pkgver={version}", "pkgver")
        content = replace_exact(content, r"^pkgrel=.*$", "pkgrel=1", "pkgrel")
        content = replace_exact(content, r"^_release_tag=.*$", f"_release_tag={tag}", "_release_tag")
        content = replace_exact(
            content,
            r"^sha256sums=\('[0-9a-f]{64}'\)$",
            f"sha256sums=('{sha256}')",
            "sha256sums",
        )
    except ValueError as exc:
        print(f"Erreur: {exc}", file=sys.stderr)
        return 1

    pkgbuild.write_text(content, encoding="utf-8")
    print(f"[OK] {pkgbuild.relative_to(args.repo_root.resolve())} -> {version} ({tag})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
