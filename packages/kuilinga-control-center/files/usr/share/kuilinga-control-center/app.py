#!/usr/bin/env python3
"""Centre de Contrôle KuilingaOS — Interface PyQt6 native (sans WebEngine)."""

import os
import sys

from PyQt6.QtCore import Qt, QSize
from PyQt6.QtGui import QIcon, QPixmap
from PyQt6.QtWidgets import (
    QApplication,
    QFrame,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QListWidget,
    QListWidgetItem,
    QMainWindow,
    QPushButton,
    QScrollArea,
    QStackedWidget,
    QVBoxLayout,
    QWidget,
)

import core

STYLESHEET = """
QMainWindow, QWidget {
    background-color: #090e13;
    color: #f3f4f6;
    font-family: "Inter", "Noto Sans", sans-serif;
    font-size: 13px;
}
QLabel {
    background: transparent;
}
#sidebar {
    background-color: #0d141a;
    border-right: 1px solid #1b2832;
}
#brandTitle {
    font-size: 18px;
    font-weight: 700;
    color: #ffffff;
}
#brandBadge {
    font-size: 11px;
    color: #34d399;
}
QListWidget#navList {
    background: transparent;
    border: none;
    outline: none;
}
QListWidget#navList::item {
    padding: 12px 14px;
    margin: 3px 8px;
    border-radius: 8px;
    color: #94a3b8;
    font-weight: 500;
}
QListWidget#navList::item:hover {
    background-color: #141d24;
    color: #f3f4f6;
}
QListWidget#navList::item:selected {
    background-color: #10b981;
    color: #030712;
    font-weight: 700;
}
QFrame.card {
    background-color: #101820;
    border: 1px solid #1e2d38;
    border-radius: 14px;
}
QFrame.heroCard {
    background-color: #0c211b;
    border: 1px solid #10b981;
    border-radius: 14px;
}
QLabel.pageTitle {
    font-size: 22px;
    font-weight: 700;
    color: #ffffff;
}
QLabel.subtitle {
    color: #94a3b8;
    font-size: 13px;
}
QLabel.cardTitle {
    font-size: 15px;
    font-weight: 700;
    color: #ffffff;
}
QPushButton {
    background-color: #141d24;
    border: 1px solid #263540;
    border-radius: 8px;
    padding: 9px 16px;
    color: #f3f4f6;
    font-weight: 600;
}
QPushButton:hover {
    background-color: #1b2832;
    border-color: #10b981;
}
QPushButton.primary {
    background-color: #10b981;
    border: none;
    color: #030712;
    font-weight: 700;
}
QPushButton.primary:hover {
    background-color: #34d399;
}
QPushButton:disabled {
    background-color: #13221d;
    border: 1px solid #1c3a30;
    color: #34d399;
}
QLineEdit {
    background-color: #111820;
    border: 1px solid #263540;
    border-radius: 8px;
    padding: 9px 12px;
    color: #f3f4f6;
}
QLineEdit:focus {
    border-color: #10b981;
}
"""


def make_card(title, desc, btn_label, callback, primary=False, hero=False):
    frame = QFrame()
    frame.setProperty("class", "heroCard" if hero else "card")
    layout = QVBoxLayout(frame)
    layout.setContentsMargins(18, 16, 18, 16)
    layout.setSpacing(8)

    lbl_title = QLabel(title)
    lbl_title.setProperty("class", "cardTitle")
    lbl_desc = QLabel(desc)
    lbl_desc.setProperty("class", "subtitle")
    lbl_desc.setWordWrap(True)

    btn = QPushButton(btn_label)
    if primary:
        btn.setProperty("class", "primary")
    btn.setCursor(Qt.CursorShape.PointingHandCursor)
    btn.clicked.connect(callback)

    layout.addWidget(lbl_title)
    layout.addWidget(lbl_desc)
    layout.addStretch(1)
    layout.addWidget(btn, alignment=Qt.AlignmentFlag.AlignLeft)
    return frame, btn


class ControlCenterWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Centre de Contrôle KuilingaOS")
        self.setMinimumSize(QSize(800, 540))
        self.resize(940, 620)
        self.setStyleSheet(STYLESHEET)

        icon_path = "/usr/share/pixmaps/kuilinga-logo.png"
        if os.path.exists(icon_path):
            self.setWindowIcon(QIcon(icon_path))

        root = QWidget()
        self.setCentralWidget(root)
        main_layout = QHBoxLayout(root)
        main_layout.setContentsMargins(0, 0, 0, 0)
        main_layout.setSpacing(0)

        # Sidebar
        sidebar = QWidget()
        sidebar.setObjectName("sidebar")
        sidebar.setFixedWidth(220)
        sb_layout = QVBoxLayout(sidebar)
        sb_layout.setContentsMargins(12, 20, 12, 16)
        sb_layout.setSpacing(12)

        brand_row = QHBoxLayout()
        if os.path.exists(icon_path):
            logo = QLabel()
            logo.setPixmap(QPixmap(icon_path).scaled(34, 34, Qt.AspectRatioMode.KeepAspectRatio, Qt.TransformationMode.SmoothTransformation))
            brand_row.addWidget(logo)
        brand_col = QVBoxLayout()
        brand_col.setSpacing(2)
        title = QLabel("KuilingaOS")
        title.setObjectName("brandTitle")
        self.badge_lbl = QLabel("Session Live")
        self.badge_lbl.setObjectName("brandBadge")
        brand_col.addWidget(title)
        brand_col.addWidget(self.badge_lbl)
        brand_row.addLayout(brand_col)
        brand_row.addStretch(1)
        sb_layout.addLayout(brand_row)

        self.nav = QListWidget()
        self.nav.setObjectName("navList")
        for label in ("Accueil", "Configuration", "Logithèque", "Aide & Support"):
            self.nav.addItem(QListWidgetItem(label))
        self.nav.setCurrentRow(0)
        sb_layout.addWidget(self.nav)

        footer = QLabel("KuilingaOS v2 • Emerald Dark")
        footer.setProperty("class", "subtitle")
        footer.setAlignment(Qt.AlignmentFlag.AlignCenter)
        sb_layout.addWidget(footer)

        # Pages
        self.pages = QStackedWidget()
        self.pages.addWidget(self._build_welcome_page())
        self.pages.addWidget(self._build_config_page())
        self.pages.addWidget(self._build_apps_page())
        self.pages.addWidget(self._build_help_page())

        self.nav.currentRowChanged.connect(self.pages.setCurrentIndex)

        main_layout.addWidget(sidebar)
        main_layout.addWidget(self.pages, stretch=1)
        self.refresh_state()

    def _wrap_scroll(self, widget):
        scroll = QScrollArea()
        scroll.setWidgetResizable(True)
        scroll.setFrameShape(QFrame.Shape.NoFrame)
        scroll.setWidget(widget)
        return scroll

    def _build_welcome_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        layout.setContentsMargins(28, 24, 28, 24)
        layout.setSpacing(16)

        self.welcome_title = QLabel("Bienvenue sur KuilingaOS")
        self.welcome_title.setProperty("class", "pageTitle")
        sub = QLabel("Votre espace de contrôle natif, rapide et sécurisé.")
        sub.setProperty("class", "subtitle")
        layout.addWidget(self.welcome_title)
        layout.addWidget(sub)

        self.hero_card, _ = make_card(
            "Installer KuilingaOS sur ce PC",
            "Installation guidée hors-ligne (disque complet, dual boot Windows/Linux avec rollback automatique, chiffrement LUKS).",
            "Démarrer l'installateur",
            core.open_installer,
            primary=True,
            hero=True,
        )
        layout.addWidget(self.hero_card)

        grid = QGridLayout()
        grid.setSpacing(14)
        c1, _ = make_card(
            "Kuilinga Office",
            "Suite bureautique native Rust (Kuilinga Write avec K.AI hors-ligne, Equa, Prez et Okular PDF).",
            "Ouvrir Kuilinga Write",
            lambda: core.safe_launch(["kuilinga-write"], "Kuilinga Write"),
        )
        c2, _ = make_card(
            "Navigateur Firefox",
            "Navigation sécurisée avec HTTPS-Only, protection pistage stricte et DNS-over-HTTPS.",
            "Lancer Firefox",
            lambda: core.safe_launch(["firefox"], "Firefox"),
        )
        c3, _ = make_card(
            "Mises à jour KuilingaOS",
            "Met à jour le système, les paquets signés [kuilinga] et les correctifs de sécurité (pacman -Syu).",
            "Mettre à jour",
            core.open_system_update,
            primary=True,
        )
        c4, _ = make_card(
            "Diagnostic Réseau",
            "Vérifie NetworkManager, la connectivité IP et la résolution DNS chiffrée (DoT).",
            "Tester le réseau",
            core.open_network_diag,
        )
        c5, _ = make_card(
            "Paramètres Système",
            "Personnalisation KDE Plasma 6, écrans, Bluetooth, Wi-Fi et imprimantes.",
            "Ouvrir les paramètres",
            lambda: core.safe_launch(["systemsettings"], "les paramètres système"),
        )
        c6, _ = make_card(
            "Profils Métiers (Logithèque)",
            "Installez en 1 clic les packs Bureautique, Administration, Développement ou Multimédia.",
            "Ouvrir la Logithèque",
            lambda: self.nav.setCurrentRow(2),
        )
        grid.addWidget(c1, 0, 0)
        grid.addWidget(c2, 0, 1)
        grid.addWidget(c3, 1, 0)
        grid.addWidget(c4, 1, 1)
        grid.addWidget(c5, 2, 0)
        grid.addWidget(c6, 2, 1)
        layout.addLayout(grid)
        layout.addStretch(1)
        return self._wrap_scroll(page)

    def _build_config_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        layout.setContentsMargins(28, 24, 28, 24)
        layout.setSpacing(16)

        title = QLabel("Configuration rapide")
        title.setProperty("class", "pageTitle")
        layout.addWidget(title)

        kb_card = QFrame()
        kb_card.setProperty("class", "card")
        kb_layout = QVBoxLayout(kb_card)
        kb_layout.setContentsMargins(18, 16, 18, 16)
        kb_layout.setSpacing(10)
        kb_title = QLabel("Disposition du clavier")
        kb_title.setProperty("class", "cardTitle")
        self.kb_status = QLabel("Clavier actuel : Français (AZERTY)")
        self.kb_status.setProperty("class", "subtitle")
        kb_row = QHBoxLayout()
        self.btn_fr = QPushButton("Français (AZERTY)")
        self.btn_us = QPushButton("Anglais (QWERTY)")
        self.btn_fr.clicked.connect(lambda: self._apply_keyboard("fr"))
        self.btn_us.clicked.connect(lambda: self._apply_keyboard("us"))
        kb_row.addWidget(self.btn_fr)
        kb_row.addWidget(self.btn_us)
        kb_row.addStretch(1)
        kb_layout.addWidget(kb_title)
        kb_layout.addWidget(self.kb_status)
        kb_layout.addLayout(kb_row)
        layout.addWidget(kb_card)

        info_card = QFrame()
        info_card.setProperty("class", "card")
        info_layout = QVBoxLayout(info_card)
        info_layout.setContentsMargins(18, 16, 18, 16)
        info_title = QLabel("État du système")
        info_title.setProperty("class", "cardTitle")
        self.session_info = QLabel("")
        self.session_info.setProperty("class", "subtitle")
        info_layout.addWidget(info_title)
        info_layout.addWidget(self.session_info)
        layout.addWidget(info_card)
        layout.addStretch(1)
        return self._wrap_scroll(page)

    def _build_apps_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        layout.setContentsMargins(28, 24, 28, 24)
        layout.setSpacing(14)

        title = QLabel("Logithèque KuilingaOS")
        title.setProperty("class", "pageTitle")
        layout.addWidget(title)

        self.search_input = QLineEdit()
        self.search_input.setPlaceholderText("Rechercher une application (VLC, GIMP, VS Code…)")
        self.search_input.textChanged.connect(self._filter_apps)
        layout.addWidget(self.search_input)

        self.apps_grid = QGridLayout()
        self.apps_grid.setSpacing(12)
        self.app_cards = {}
        self.app_buttons = {}

        for idx, (key, meta) in enumerate(core.CATALOG.items()):
            card, btn = make_card(
                f"{meta['name']}  •  {meta['category']}",
                meta["desc"],
                "Installer",
                lambda _checked=False, k=key: core.install_package(k),
                primary=True,
            )
            self.app_cards[key] = (card, f"{meta['name']} {meta['desc']} {meta['category']}".lower())
            self.app_buttons[key] = btn
            self.apps_grid.addWidget(card, idx // 2, idx % 2)

        layout.addLayout(self.apps_grid)
        self.empty_apps_lbl = QLabel("Aucune application ne correspond à votre recherche.")
        self.empty_apps_lbl.setProperty("class", "subtitle")
        self.empty_apps_lbl.hide()
        layout.addWidget(self.empty_apps_lbl)
        layout.addStretch(1)
        return self._wrap_scroll(page)

    def _build_help_page(self):
        page = QWidget()
        layout = QVBoxLayout(page)
        layout.setContentsMargins(28, 24, 28, 24)
        layout.setSpacing(14)

        title = QLabel("Aide & Questions fréquentes")
        title.setProperty("class", "pageTitle")
        layout.addWidget(title)

        faqs = [
            (
                "Mot de passe en session Live ?",
                "Un mot de passe aléatoire est généré à chaque démarrage dans ~/Desktop/MOT-DE-PASSE-LIVE.txt. "
                "L'installateur KuilingaOS ne demande pas de mot de passe.",
            ),
            (
                "Kuilinga Office fonctionne-t-il sans Internet ?",
                "Oui : Word, Excel, PowerPoint et PDF tournent 100 % en local et hors-ligne.",
            ),
            (
                "Comment mettre à jour KuilingaOS ?",
                "Après installation, les mises à jour système, sécurité et thème KDE arrivent via `sudo pacman -Syu`.",
            ),
        ]
        for q, a in faqs:
            card = QFrame()
            card.setProperty("class", "card")
            c_layout = QVBoxLayout(card)
            c_layout.setContentsMargins(18, 14, 18, 14)
            lq = QLabel(q)
            lq.setProperty("class", "cardTitle")
            la = QLabel(a)
            la.setProperty("class", "subtitle")
            la.setWordWrap(True)
            c_layout.addWidget(lq)
            c_layout.addWidget(la)
            layout.addWidget(card)

        layout.addStretch(1)
        return self._wrap_scroll(page)

    def _apply_keyboard(self, layout_code):
        core.set_keyboard(layout_code)
        self.refresh_state()

    def _filter_apps(self, text):
        q = text.strip().lower()
        visible = 0
        for card, haystack in self.app_cards.values():
            match = (not q) or (q in haystack)
            card.setVisible(match)
            if match:
                visible += 1
        self.empty_apps_lbl.setVisible(visible == 0)

    def refresh_state(self):
        state = core.detect_system_state()
        self.welcome_title.setText(f"Bonjour, {state['user']} !")
        if state["is_live"]:
            self.badge_lbl.setText("Session Live")
            self.hero_card.show()
            mode_txt = "Session Live (non persistante)"
        else:
            self.badge_lbl.setText("Système installé")
            self.hero_card.hide()
            mode_txt = "Système installé (persistant)"

        kb_label = core.KEYBOARD_LAYOUTS.get(state["layout"], "Français (AZERTY)")
        self.kb_status.setText(f"Clavier actuel : {kb_label}")
        self.session_info.setText(
            f"Mode : {mode_txt}\nUtilisateur : {state['user']}\nClavier : {kb_label}\nPare-feu : firewalld (zone DROP)"
        )

        installed = set(state["installed_apps"])
        for key, btn in self.app_buttons.items():
            if key in installed:
                btn.setText("Installé")
                btn.setEnabled(False)
            else:
                btn.setText("Installer")
                btn.setEnabled(True)


def main():
    app = QApplication(sys.argv)
    window = ControlCenterWindow()
    window.show()
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
