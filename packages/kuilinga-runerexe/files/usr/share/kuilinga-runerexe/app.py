#!/usr/bin/env python3
"""Interface Kuilinga Emerald Dark pour lancer les fichiers .exe avec Wine."""

import os
import sys
from pathlib import Path

from PyQt6.QtCore import Qt
from PyQt6.QtGui import QDragEnterEvent, QDropEvent, QIcon, QPixmap
from PyQt6.QtWidgets import (
    QApplication,
    QFileDialog,
    QFrame,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QMainWindow,
    QPushButton,
    QVBoxLayout,
    QWidget,
)

import runner

LOGO_PATH = "/usr/share/pixmaps/kuilinga-logo.png"
STYLESHEET = """
QMainWindow, QWidget {
    background-color: #090e13;
    color: #f3f4f6;
    font-family: "Inter", "Noto Sans", sans-serif;
    font-size: 13px;
}
QLabel { background: transparent; }
#brandRail {
    background-color: #0d141a;
    border-right: 1px solid #1b2832;
}
#brandName { color: #ffffff; font-size: 19px; font-weight: 700; }
#brandProduct { color: #34d399; font-size: 14px; font-weight: 600; }
#brandCaption { color: #94a3b8; font-size: 11px; }
#pageTitle { color: #ffffff; font-size: 23px; font-weight: 700; }
#subtitle { color: #94a3b8; font-size: 13px; }
#fileArea {
    background-color: #101820;
    border: 1px solid #263540;
    border-radius: 12px;
}
#fileArea[dragActive="true"] { border: 2px solid #10b981; }
#fileLabel { color: #f3f4f6; font-size: 14px; font-weight: 600; }
#status { color: #94a3b8; min-height: 20px; }
QLineEdit {
    background-color: #111820;
    border: 1px solid #263540;
    border-radius: 8px;
    padding: 10px 12px;
    color: #f3f4f6;
    selection-background-color: #10b981;
}
QLineEdit:focus { border-color: #10b981; }
QPushButton {
    min-height: 42px;
    background-color: #141d24;
    border: 1px solid #263540;
    border-radius: 8px;
    padding: 0 16px;
    color: #f3f4f6;
    font-weight: 600;
}
QPushButton:hover { background-color: #1b2832; border-color: #10b981; }
QPushButton:focus { border: 2px solid #34d399; }
QPushButton#launchButton {
    background-color: #10b981;
    border: none;
    color: #030712;
    font-weight: 700;
}
QPushButton#launchButton:hover { background-color: #34d399; }
QPushButton:disabled { color: #64748b; background-color: #111820; }
"""


class RunExeWindow(QMainWindow):
    def __init__(self, initial_path=""):
        super().__init__()
        self.setWindowTitle("Kuilinga RunEXE")
        self.setWindowIcon(QIcon(LOGO_PATH))
        self.setMinimumSize(680, 430)
        self.resize(760, 470)
        self.setAcceptDrops(True)
        self.setStyleSheet(STYLESHEET)

        root = QWidget()
        root.setAcceptDrops(True)
        self.setCentralWidget(root)
        layout = QHBoxLayout(root)
        layout.setContentsMargins(0, 0, 0, 0)
        layout.setSpacing(0)

        rail = QWidget()
        rail.setObjectName("brandRail")
        rail.setFixedWidth(196)
        rail_layout = QVBoxLayout(rail)
        rail_layout.setContentsMargins(22, 28, 22, 22)
        rail_layout.setSpacing(10)
        rail_layout.addStretch(1)

        logo = QLabel()
        logo.setAlignment(Qt.AlignmentFlag.AlignLeft | Qt.AlignmentFlag.AlignVCenter)
        logo.setPixmap(QPixmap(LOGO_PATH).scaled(
            58, 58,
            Qt.AspectRatioMode.KeepAspectRatio,
            Qt.TransformationMode.SmoothTransformation,
        ))
        rail_layout.addWidget(logo)
        brand = QLabel("Kuilinga")
        brand.setObjectName("brandName")
        rail_layout.addWidget(brand)
        product = QLabel("RunEXE")
        product.setObjectName("brandProduct")
        rail_layout.addWidget(product)
        rail_layout.addSpacing(14)
        caption = QLabel("Compatibilité Windows\nsur KuilingaOS")
        caption.setObjectName("brandCaption")
        caption.setWordWrap(True)
        rail_layout.addWidget(caption)
        rail_layout.addStretch(1)
        rail_layout.addWidget(QLabel("KuilingaOS · Emerald Dark"))

        content = QWidget()
        content_layout = QVBoxLayout(content)
        content_layout.setContentsMargins(34, 34, 34, 28)
        content_layout.setSpacing(14)

        title = QLabel("Lancer un programme Windows")
        title.setObjectName("pageTitle")
        content_layout.addWidget(title)
        subtitle = QLabel("Choisis un fichier .exe ou dépose-le dans cette fenêtre.")
        subtitle.setObjectName("subtitle")
        subtitle.setWordWrap(True)
        content_layout.addWidget(subtitle)

        file_area = QFrame()
        file_area.setObjectName("fileArea")
        file_area.setAcceptDrops(True)
        file_area.setProperty("dragActive", False)
        file_layout = QVBoxLayout(file_area)
        file_layout.setContentsMargins(18, 17, 18, 17)
        file_layout.setSpacing(10)
        file_label = QLabel("Fichier du programme")
        file_label.setObjectName("fileLabel")
        file_layout.addWidget(file_label)

        path_row = QHBoxLayout()
        path_row.setSpacing(9)
        self.path_input = QLineEdit()
        self.path_input.setPlaceholderText("Chemin vers un fichier .exe")
        self.path_input.setClearButtonEnabled(True)
        self.path_input.setAccessibleName("Chemin du fichier exécutable Windows")
        self.path_input.returnPressed.connect(self.launch)
        path_row.addWidget(self.path_input, 1)
        self.browse_button = QPushButton("Parcourir…")
        self.browse_button.setCursor(Qt.CursorShape.PointingHandCursor)
        self.browse_button.clicked.connect(self.browse)
        path_row.addWidget(self.browse_button)
        file_layout.addLayout(path_row)
        content_layout.addWidget(file_area)

        self.status = QLabel("Les fichiers .exe sont lancés avec Wine.")
        self.status.setObjectName("status")
        self.status.setWordWrap(True)
        content_layout.addWidget(self.status)
        content_layout.addStretch(1)

        actions = QHBoxLayout()
        actions.setSpacing(9)
        self.settings_button = QPushButton("Réglages Wine")
        self.settings_button.setCursor(Qt.CursorShape.PointingHandCursor)
        self.settings_button.clicked.connect(self.open_settings)
        actions.addWidget(self.settings_button)
        actions.addStretch(1)
        self.launch_button = QPushButton("Lancer le programme")
        self.launch_button.setObjectName("launchButton")
        self.launch_button.setCursor(Qt.CursorShape.PointingHandCursor)
        self.launch_button.setDefault(True)
        self.launch_button.clicked.connect(self.launch)
        actions.addWidget(self.launch_button)
        content_layout.addLayout(actions)

        layout.addWidget(rail)
        layout.addWidget(content, 1)
        if initial_path:
            self.set_executable(initial_path)

    def set_executable(self, path):
        self.path_input.setText(str(Path(path).expanduser()))
        self.status.setText("Vérifie le fichier, puis lance le programme.")

    def browse(self):
        path, _ = QFileDialog.getOpenFileName(
            self,
            "Choisir un programme Windows",
            os.path.expanduser("~"),
            "Programmes Windows (*.exe);;Tous les fichiers (*)",
        )
        if path:
            self.set_executable(path)

    def launch(self):
        ok, message = runner.launch_executable(self.path_input.text())
        self.status.setText(message)
        self.status.setStyleSheet("color: #34d399;" if ok else "color: #f87171;")
        if not ok:
            self.path_input.setFocus()
            self.path_input.selectAll()

    def open_settings(self):
        ok, message = runner.open_wine_settings()
        self.status.setText(message)
        self.status.setStyleSheet("color: #34d399;" if ok else "color: #f87171;")

    def dragEnterEvent(self, event: QDragEnterEvent):
        if any(url.isLocalFile() for url in event.mimeData().urls()):
            event.acceptProposedAction()

    def dropEvent(self, event: QDropEvent):
        for url in event.mimeData().urls():
            if url.isLocalFile():
                self.set_executable(url.toLocalFile())
                event.acceptProposedAction()
                return


def main(argv=None):
    initial_path = runner.parse_executable_args(argv)
    app = QApplication(sys.argv[:1])
    app.setApplicationName("Kuilinga RunEXE")
    app.setOrganizationName("Kuilinga")
    app.setWindowIcon(QIcon(LOGO_PATH))
    window = RunExeWindow(initial_path)
    window.show()
    return app.exec()


if __name__ == "__main__":
    raise SystemExit(main())
