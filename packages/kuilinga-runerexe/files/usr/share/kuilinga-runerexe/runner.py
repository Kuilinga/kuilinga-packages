"""Lancement contrôlé de programmes Windows à l'aide de Wine."""

import argparse
from pathlib import Path
import shutil
import subprocess


def parse_executable_args(argv=None):
    parser = argparse.ArgumentParser(prog="kuilinga-runerexe")
    parser.add_argument("--open", dest="open_executable", metavar="FICHIER")
    parser.add_argument("executable", nargs="?", metavar="FICHIER")
    args = parser.parse_args(argv)
    return args.open_executable or args.executable or ""


def launch_executable(path, wine_binary=None):
    executable = Path(path).expanduser()
    if executable.suffix.lower() != ".exe":
        return False, "Choisis un fichier portant l’extension .exe."
    if not executable.is_file():
        return False, "Ce fichier n’existe pas ou n’est pas accessible."

    binary = wine_binary or shutil.which("wine")
    if not binary:
        return False, "Wine est introuvable. Réinstalle kuilinga-runerexe."

    try:
        subprocess.Popen(
            [binary, str(executable.resolve())],
            cwd=str(executable.resolve().parent),
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    except OSError as exc:
        return False, f"Impossible de démarrer Wine : {exc.strerror or exc}."
    return True, "Le lancement a été transmis à Wine."


def open_wine_settings(winecfg_binary=None):
    binary = winecfg_binary or shutil.which("winecfg")
    if not binary:
        return False, "winecfg est introuvable. Réinstalle Wine."
    try:
        subprocess.Popen(
            [binary],
            stdin=subprocess.DEVNULL,
            start_new_session=True,
        )
    except OSError as exc:
        return False, f"Impossible d’ouvrir les réglages Wine : {exc.strerror or exc}."
    return True, "Les réglages Wine sont en cours d’ouverture."
