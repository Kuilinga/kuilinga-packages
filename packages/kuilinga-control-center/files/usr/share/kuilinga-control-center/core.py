#!/usr/bin/env python3
"""Logique métier du Centre de Contrôle KuilingaOS (testable sans Qt)."""

import getpass
import os
import shutil
import subprocess

CATALOG = {
    "kuilinga-meta-office": {
        "pkg": "kuilinga-meta-office",
        "bin": None,
        "name": "Pack Bureautique & Impression",
        "desc": "Suite complète : imprimantes CUPS, scanner, correcteur FR et polices étendues.",
        "category": "Profils KuilingaOS",
    },
    "kuilinga-meta-admin": {
        "pkg": "kuilinga-meta-admin",
        "bin": None,
        "name": "Pack Administration & Réseau",
        "desc": "Outils sysadmin : WireGuard, Remmina, KeePassXC, Nmap, tcpdump, btop, rclone.",
        "category": "Profils KuilingaOS",
    },
    "kuilinga-meta-dev": {
        "pkg": "kuilinga-meta-dev",
        "bin": None,
        "name": "Pack Développement",
        "desc": "Environnement complet : VS Code, Docker, Node.js, Python, jq, ripgrep, ShellCheck.",
        "category": "Profils KuilingaOS",
    },
    "kuilinga-meta-multimedia": {
        "pkg": "kuilinga-meta-multimedia",
        "bin": None,
        "name": "Pack Multimédia & Création",
        "desc": "Création audio/vidéo/image : VLC, GIMP, Inkscape, OBS Studio, Audacity, codecs.",
        "category": "Profils KuilingaOS",
    },
    "kuilinga-wallpapers": {
        "pkg": "kuilinga-wallpapers",
        "bin": None,
        "name": "Fonds d'écran KuilingaOS",
        "desc": "Collection officielle de fonds d'écran Emerald Dark haute résolution.",
        "category": "Personnalisation",
    },
    "kuilinga-apparmor-profiles": {
        "pkg": "kuilinga-apparmor-profiles",
        "bin": None,
        "name": "Profils AppArmor KuilingaOS",
        "desc": "Profils de confinement MAC dédiés aux applications KuilingaOS.",
        "category": "Sécurité",
    },
    "chromium": {
        "pkg": "chromium",
        "bin": "chromium",
        "name": "Chromium",
        "desc": "Navigateur web open-source rapide et léger.",
        "category": "Internet",
    },
    "code": {
        "pkg": "code",
        "bin": "code",
        "name": "VS Code (OSS)",
        "desc": "Éditeur de code moderne pour le développement.",
        "category": "Développement",
    },
    "gimp": {
        "pkg": "gimp",
        "bin": "gimp",
        "name": "GIMP",
        "desc": "Retouche photo et création graphique avancée.",
        "category": "Création",
    },
    "inkscape": {
        "pkg": "inkscape",
        "bin": "inkscape",
        "name": "Inkscape",
        "desc": "Dessin vectoriel SVG professionnel.",
        "category": "Création",
    },
    "obs-studio": {
        "pkg": "obs-studio",
        "bin": "obs",
        "name": "OBS Studio",
        "desc": "Enregistrement d'écran et diffusion vidéo.",
        "category": "Multimédia",
    },
    "vlc": {
        "pkg": "vlc",
        "bin": "vlc",
        "name": "VLC",
        "desc": "Lecteur multimédia universel (audio & vidéo).",
        "category": "Multimédia",
    },
    "kuilinga-runerexe": {
        "pkg": "kuilinga-runerexe",
        "bin": "kuilingaexe",
        "name": "KuilingaEXE",
        "desc": "Lancez et isolez vos applications Windows (.exe / .msi) sur KuilingaOS.",
        "category": "Système",
    },
}

KEYBOARD_LAYOUTS = {"fr": "Français (AZERTY)", "us": "Anglais (QWERTY)"}

INSTALL_SCRIPT = (
    'echo "=== LOGITHÈQUE KUILINGAOS ===";'
    'echo "Mise à jour du système et installation de : $1";'
    'echo "Mot de passe administrateur requis (voir MOT-DE-PASSE-LIVE.txt en live).";'
    'echo "";'
    'sudo pacman -Syu --needed -- "$1";'
    'echo "";'
    'read -r -p "Appuyez sur Entrée pour fermer cette fenêtre..."'
)

UPDATE_SCRIPT = (
    'echo "=== MISE À JOUR KUILINGAOS (pacman -Syu) ===";'
    'echo "Synchronisation des dépôts Arch Linux et [kuilinga] signés GPG...";'
    'echo "Mot de passe administrateur requis.";'
    'echo "";'
    'sudo pacman -Syu;'
    'echo "";'
    'read -r -p "Mise à jour terminée. Appuyez sur Entrée pour fermer..."'
)

DIAG_SCRIPT = (
    "echo '=== DIAGNOSTIC RÉSEAU KUILINGAOS ==='; "
    "echo '[1/3] État NetworkManager :'; nmcli general status 2>/dev/null || true; "
    "echo; echo '[2/3] Test IP (1.1.1.1) :'; ping -c 3 1.1.1.1 || true; "
    "echo; echo '[3/3] Test DNS (kuilinga.tech) :'; getent hosts kuilinga.tech || echo 'Résolution DNS indisponible'; "
    "echo; read -r -p 'Appuyez sur Entrée pour fermer cette fenêtre...'"
)


def notify(message):
    try:
        subprocess.Popen(["notify-send", "-a", "KuilingaOS", "Centre de Contrôle", message])
    except OSError:
        pass


def safe_launch(cmd, label):
    try:
        subprocess.Popen(cmd)
        return True
    except OSError as exc:
        notify(f"Impossible de lancer {label} ({exc.strerror or exc}).")
        return False


def install_package(pkg_key):
    entry = CATALOG.get(pkg_key)
    if not entry:
        return False
    return safe_launch(
        ["konsole", "-e", "bash", "-c", INSTALL_SCRIPT, "kuilinga-install-pkg", entry["pkg"]],
        f"l'installation de {entry['name']}",
    )


def open_system_update():
    return safe_launch(
        ["konsole", "-e", "bash", "-c", UPDATE_SCRIPT],
        "la mise à jour système KuilingaOS",
    )


def open_installer():
    if not os.path.isdir("/run/archiso"):
        notify("KuilingaOS est déjà installé sur cet ordinateur.")
        return False
    return safe_launch(["konsole", "--hold", "-e", "sudo", "kuilinga-install"], "l'installateur KuilingaOS")


def open_network_diag():
    return safe_launch(["konsole", "-e", "bash", "-c", DIAG_SCRIPT], "le diagnostic réseau")


def set_keyboard(layout):
    if layout not in KEYBOARD_LAYOUTS:
        return False
    variant = "oss" if layout == "fr" else ""
    try:
        subprocess.run(
            ["kwriteconfig6", "--file", "kxkbrc", "--group", "Layout", "--key", "Use", "true"],
            check=True,
        )
        subprocess.run(
            ["kwriteconfig6", "--file", "kxkbrc", "--group", "Layout", "--key", "LayoutList", layout],
            check=True,
        )
        subprocess.run(
            ["kwriteconfig6", "--file", "kxkbrc", "--group", "Layout", "--key", "VariantList", variant],
            check=True,
        )
        subprocess.run(
            ["dbus-send", "--session", "--type=signal", "/Layouts", "org.kde.keyboard.reloadConfig"],
            check=True,
        )
    except (OSError, subprocess.CalledProcessError):
        pass
    if os.environ.get("XDG_SESSION_TYPE") == "x11" and shutil.which("setxkbmap"):
        try:
            subprocess.run(["setxkbmap", layout], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
        except OSError:
            pass
    notify(f"Clavier : {KEYBOARD_LAYOUTS[layout]}")
    return True


def _installed_pacman_pkgs():
    try:
        out = subprocess.check_output(["pacman", "-Qq"], text=True, stderr=subprocess.DEVNULL)
        return set(out.splitlines())
    except (OSError, subprocess.CalledProcessError):
        return set()


def detect_system_state():
    is_live = os.path.isdir("/run/archiso")
    user = getpass.getuser() or "Utilisateur"
    layout = "fr"
    kxkbrc = os.path.expanduser("~/.config/kxkbrc")
    try:
        with open(kxkbrc, "r", encoding="utf-8") as handle:
            for line in handle:
                if line.startswith("LayoutList="):
                    val = line.split("=", 1)[1].strip().split(",")[0]
                    if val in KEYBOARD_LAYOUTS:
                        layout = val
                    break
    except OSError:
        pass
    pacman_pkgs = _installed_pacman_pkgs()
    installed = sorted(
        k
        for k, meta in CATALOG.items()
        if (meta["pkg"] in pacman_pkgs) or (meta["bin"] and shutil.which(meta["bin"]))
    )
    return {
        "is_live": is_live,
        "user": user,
        "layout": layout,
        "installed_apps": installed,
    }
