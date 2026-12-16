#!/usr/bin/env python3
"""Importe et optimise des images (PNG/JPG/WebP) dans kuilinga-wallpapers.

Usage :
  ./scripts/import-wallpapers.py /home/hunter/.projet/kuilinga-packages
  ./scripts/import-wallpapers.py /chemin/vers/mes-fonds

Redimensionne au maximum en 3840x2160 (4K) et convertit en WebP (qualité 86)
dans packages/kuilinga-wallpapers/files/usr/share/wallpapers/kuilinga-collection/
pour la sélection aléatoire du bureau Plasma 6 et de l'écran SDDM Kuilinga Glass.
Utilise Pillow si disponible, sinon ffmpeg automatiquement.
"""

import os
import re
import shutil
import subprocess
import sys

try:
    from PIL import Image
except ImportError:
    Image = None

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(
    ROOT,
    "packages",
    "kuilinga-wallpapers",
    "files",
    "usr",
    "share",
    "wallpapers",
    "kuilinga-collection",
)
SKIP_NAMES = {"kuilinga_logo_user.png", "logo.png", "kuilinga-logo.png"}
VALID_EXTS = {".png", ".jpg", ".jpeg", ".webp"}


def slugify(name):
    base = os.path.splitext(name)[0].lower()
    slug = re.sub(r"[^a-z0-9]+", "-", base).strip("-")
    return slug or "wallpaper"


def convert_with_ffmpeg(src_path, out_path):
    cmd = [
        "ffmpeg",
        "-loglevel",
        "error",
        "-y",
        "-i",
        src_path,
        "-vf",
        "scale='min(3840,iw)':'min(2160,ih)':force_original_aspect_ratio=decrease",
        "-c:v",
        "libwebp",
        "-quality",
        "86",
        out_path,
    ]
    subprocess.run(cmd, check=True)


def import_from(src_dir):
    if Image is None and not shutil.which("ffmpeg"):
        print("Erreur : installez python-pillow ou ffmpeg.", file=sys.stderr)
        sys.exit(1)

    os.makedirs(DEST, exist_ok=True)
    imported = 0
    for entry in sorted(os.listdir(src_dir)):
        if entry in SKIP_NAMES:
            continue
        path = os.path.join(src_dir, entry)
        if not os.path.isfile(path):
            continue
        ext = os.path.splitext(entry)[1].lower()
        if ext not in VALID_EXTS:
            continue
        out_name = f"custom-{slugify(entry)}.webp"
        out_path = os.path.join(DEST, out_name)
        if Image is not None:
            with Image.open(path) as img:
                w, h = img.size
                if max(w, h) < 1000:
                    print(f"  [SKIP] {entry} ({w}x{h} trop petit)")
                    continue
                rgb = img.convert("RGB")
                rgb.thumbnail((3840, 2160), Image.Resampling.LANCZOS)
                rgb.save(out_path, "WEBP", quality=86, method=6)
        else:
            convert_with_ffmpeg(path, out_path)
        size_kb = os.path.getsize(out_path) // 1024
        print(f"  [OK]   {entry} -> {out_name} ({size_kb} Ko)")
        imported += 1

    if imported == 0:
        print(f"Aucune image trouvée dans {src_dir}")
    else:
        print(f"\n{imported} fond(s) importé(s) dans {DEST}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(f"Usage: {sys.argv[0]} <dossier-images>", file=sys.stderr)
        sys.exit(1)
    for folder in sys.argv[1:]:
        if os.path.isdir(folder):
            import_from(folder)
        else:
            print(f"Dossier introuvable : {folder}", file=sys.stderr)
            sys.exit(1)
