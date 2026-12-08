#!/usr/bin/env python3
import getpass
import json
import os
import shutil
import subprocess
import sys

# Logithèque : SEULS ces paquets peuvent être installés depuis la page.
# Le nom vient de l'URL kuilinga://install/<nom> : il ne doit jamais atteindre
# un shell sans passer par cette liste blanche (sinon injection de commandes).
CATALOG = {
    "chromium", "vlc", "wine", "code", "gimp", "inkscape", "obs-studio",
}

CATALOG_BINS = {
    "chromium": "chromium",
    "vlc": "vlc",
    "wine": "wine",
    "code": "code",
    "gimp": "gimp",
    "inkscape": "inkscape",
    "obs-studio": "obs",
}

KEYBOARD_LAYOUTS = {"keyboard-azerty": "fr", "keyboard-qwerty": "us"}


def notify(message):
    try:
        subprocess.Popen(["notify-send", "-a", "Centre de Contrôle Kuilinga",
                          "-i", "kuilinga-logo", "Kuilinga", message])
    except OSError:
        print(message)


def safe_launch(cmd, label):
    try:
        subprocess.Popen(cmd)
    except OSError as exc:
        print(f"Impossible de lancer {label} : {exc}")
        notify(f"Impossible de lancer {label}.")


def install_package(package):
    if package not in CATALOG:
        print(f"Paquet refusé (hors catalogue) : {package!r}")
        notify("Installation refusée : application inconnue.")
        return
    # Arguments passés en liste : aucun shell n'interprète le nom du paquet.
    # -Syu : mise à jour complète avant l'installation (Arch ne supporte pas
    # les mises à jour partielles -Sy <paquet>, qui cassent le système).
    script = (
        'echo "=== LOGITHEQUE KUILINGAOS : INSTALLATION DE $1 ==="; '
        'echo "Mise a jour du systeme puis installation (mot de passe demande)."; '
        'sudo pacman -Syu --needed -- "$1"; '
        'echo; read -r -p "Appuyez sur Entree pour fermer cette fenetre..."'
    )
    subprocess.Popen(["konsole", "-e", "bash", "-c", script, "kuilinga-install-app", package])


def set_keyboard(layout):
    variant = "oss" if layout == "fr" else ""
    # Plasma 6 est en Wayland : setxkbmap n'a aucun effet. On écrit la config
    # KDE puis on demande à Plasma de la recharger (comme le module Clavier).
    try:
        subprocess.run(["kwriteconfig6", "--file", "kxkbrc", "--group", "Layout",
                        "--key", "Use", "true"], check=True)
        subprocess.run(["kwriteconfig6", "--file", "kxkbrc", "--group", "Layout",
                        "--key", "LayoutList", layout], check=True)
        subprocess.run(["kwriteconfig6", "--file", "kxkbrc", "--group", "Layout",
                        "--key", "VariantList", variant], check=True)
        subprocess.run(["dbus-send", "--session", "--type=signal", "/Layouts",
                        "org.kde.keyboard.reloadConfig"], check=True)
    except (OSError, subprocess.CalledProcessError) as exc:
        print(f"Changement de clavier KDE impossible : {exc}")
    # Session X11 éventuelle (setxkbmap absent sous Wayland pur)
    if os.environ.get("XDG_SESSION_TYPE") == "x11" and shutil.which("setxkbmap"):
        try:
            subprocess.run(["setxkbmap", layout], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
        except OSError:
            pass
    label = "Français (AZERTY)" if layout == "fr" else "Anglais (QWERTY)"
    notify(f"Clavier : {label}")


def detect_system_state():
    is_live = os.path.isdir("/run/archiso")
    user = getpass.getuser() or "Utilisateur"
    layout = "fr"
    kxkbrc = os.path.expanduser("~/.config/kxkbrc")
    try:
        with open(kxkbrc, "r", encoding="utf-8") as f:
            for line in f:
                if line.startswith("LayoutList="):
                    val = line.split("=", 1)[1].strip().split(",")[0]
                    if val in ("fr", "us"):
                        layout = val
                    break
    except OSError:
        pass
    installed_apps = [
        pkg for pkg, binary in CATALOG_BINS.items()
        if shutil.which(binary) is not None
    ]
    return {
        "user": user,
        "isLive": is_live,
        "layout": layout,
        "installedApps": installed_apps,
    }


def launch():
    html_path = "/usr/share/kuilinga-control-center/index.html"
    if not os.path.exists(html_path):
        html_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "index.html")

    abs_html = os.path.abspath(html_path)
    print(f"Loading Kuilinga Control Center from: {abs_html}")

    try:
        try:
            from PyQt6.QtCore import Qt, QUrl, QSize
            from PyQt6.QtWidgets import QApplication, QMainWindow, QVBoxLayout, QWidget
            from PyQt6.QtWebEngineWidgets import QWebEngineView
            from PyQt6.QtWebEngineCore import QWebEnginePage
            from PyQt6.QtGui import QColor, QIcon
            no_context_menu = Qt.ContextMenuPolicy.NoContextMenu

            def run_app(app_instance):
                return app_instance.exec()
        except ImportError:
            from PyQt5.QtCore import Qt, QUrl, QSize
            from PyQt5.QtWidgets import QApplication, QMainWindow, QVBoxLayout, QWidget
            from PyQt5.QtWebEngineWidgets import QWebEngineView, QWebEnginePage
            from PyQt5.QtGui import QColor, QIcon
            no_context_menu = Qt.NoContextMenu

            def run_app(app_instance):
                return app_instance.exec_()

        allowed_url = QUrl.fromLocalFile(abs_html)

        class CustomWebEnginePage(QWebEnginePage):
            def __init__(self, parent, on_refresh=None):
                super().__init__(parent)
                self._on_refresh = on_refresh

            def acceptNavigationRequest(self, url, navigationType, isMainFrame):
                if not isMainFrame:
                    return False
                if url == allowed_url:
                    return True
                if url.scheme() == "kuilinga" and self.url() == allowed_url:
                    host = url.host()
                    path = url.path().lstrip("/")
                    action = f"{host}/{path}".rstrip("/") if host else path
                    print(f"Command Center executing: {action}")

                    if action == "install-os":
                        if not os.path.isdir("/run/archiso"):
                            notify("KuilingaOS est déjà installé sur cet ordinateur.")
                        else:
                            safe_launch(["konsole", "--hold", "-e", "sudo", "kuilinga-install"], "l'installateur")
                    elif action == "word":
                        safe_launch(["kuilinga-word"], "Kuilinga Word")
                    elif action == "firefox":
                        safe_launch(["firefox"], "Firefox")
                    elif action == "systemsettings":
                        safe_launch(["systemsettings"], "les paramètres système")
                    elif action == "network-diag":
                        diag_cmd = (
                            "echo '=== DIAGNOSTIC RÉSEAU KUILINGAOS ==='; "
                            "echo '[1/3] État NetworkManager :'; nmcli general status 2>/dev/null || true; "
                            "echo; echo '[2/3] Test IP (1.1.1.1) :'; ping -c 3 1.1.1.1 || true; "
                            "echo; echo '[3/3] Test DNS (kuilinga.tech) :'; getent hosts kuilinga.tech || echo 'Résolution DNS indisponible'; "
                            "echo; read -r -p 'Appuyez sur Entrée pour fermer cette fenêtre...'"
                        )
                        safe_launch(["konsole", "-e", "bash", "-c", diag_cmd], "le diagnostic réseau")
                    elif action in KEYBOARD_LAYOUTS:
                        set_keyboard(KEYBOARD_LAYOUTS[action])
                        if self._on_refresh:
                            self._on_refresh()
                    elif action.startswith("install/"):
                        install_package(action.split("/", 1)[1])
                    return False
                return False

        class KuilingaControlCenterApp(QMainWindow):
            def __init__(self):
                super().__init__()
                self.setWindowTitle("Centre de Contrôle Kuilinga")
                self.setMinimumSize(QSize(800, 560))
                self.resize(960, 640)

                icon_path = "/usr/share/pixmaps/kuilinga-logo.png"
                if os.path.exists(icon_path):
                    self.setWindowIcon(QIcon(icon_path))

                central_widget = QWidget(self)
                self.setCentralWidget(central_widget)
                layout = QVBoxLayout(central_widget)
                layout.setContentsMargins(0, 0, 0, 0)

                self.browser = QWebEngineView()
                self.browser.setAcceptDrops(False)
                self.browser.setContextMenuPolicy(no_context_menu)
                self.page = CustomWebEnginePage(self.browser, on_refresh=lambda: self._inject_state(True))
                self.page.setBackgroundColor(QColor("#030712"))
                self.browser.setPage(self.page)
                self.browser.loadFinished.connect(self._inject_state)
                self.browser.setUrl(allowed_url)
                layout.addWidget(self.browser)

            def _inject_state(self, ok):
                if ok:
                    payload = json.dumps(detect_system_state())
                    self.page.runJavaScript(
                        f"window.__kuilingaApplyState && window.__kuilingaApplyState({payload});"
                    )

        app = QApplication(sys.argv)
        window = KuilingaControlCenterApp()
        window.show()
        sys.exit(run_app(app))

    except ImportError as e:
        print(f"PyQt6/PyQt5 or WebEngine not found: {e}. Falling back to Firefox...")
        safe_launch(["firefox", f"file://{abs_html}"], "Firefox")


if __name__ == "__main__":
    launch()
