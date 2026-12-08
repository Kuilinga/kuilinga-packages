#!/usr/bin/env python3
"""Tests unitaires de la logique métier du Centre de Contrôle KuilingaOS v2."""

import os
import sys
import unittest
from unittest.mock import patch

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(
    0,
    os.path.join(
        ROOT,
        "packages",
        "kuilinga-control-center",
        "files",
        "usr",
        "share",
        "kuilinga-control-center",
    ),
)

import core  # noqa: E402


class TestControlCenterCore(unittest.TestCase):
    def test_install_valid_package(self):
        with patch.object(core, "safe_launch", return_value=True) as mock_launch:
            ok = core.install_package("vlc")
            self.assertTrue(ok)
            cmd = mock_launch.call_args[0][0]
            self.assertEqual(cmd[0], "konsole")
            self.assertEqual(cmd[-1], "vlc")
            self.assertIn("pacman -Syu", cmd[4])
            self.assertNotIn("--noconfirm", cmd[4])

    def test_install_rejects_injections(self):
        bad_inputs = [
            "x;reboot",
            "vlc && rm -rf ~",
            "$(id)",
            "`id`",
            "vlc|sh",
            "../../bin/sh",
            "steam",
            "",
            "VLC",
            "vlc ",
        ]
        with patch.object(core, "safe_launch") as mock_launch:
            for payload in bad_inputs:
                self.assertFalse(core.install_package(payload), f"Devrait refuser {payload!r}")
            mock_launch.assert_not_called()

    def test_set_keyboard_valid_and_invalid(self):
        with patch.object(core.subprocess, "run") as mock_run, patch.object(core, "notify"):
            self.assertTrue(core.set_keyboard("fr"))
            calls = [c[0][0] for c in mock_run.call_args_list]
            self.assertTrue(any("LayoutList" in c and "fr" in c for c in calls))
            self.assertTrue(any("org.kde.keyboard.reloadConfig" in c for c in calls))
            self.assertFalse(core.set_keyboard("de;rm -rf /"))

    def test_open_installer_blocks_on_installed_system(self):
        with patch.object(core.os.path, "isdir", return_value=False), \
             patch.object(core, "safe_launch") as mock_launch, \
             patch.object(core, "notify") as mock_notify:
            self.assertFalse(core.open_installer())
            mock_launch.assert_not_called()
            mock_notify.assert_called_once()


if __name__ == "__main__":
    unittest.main(verbosity=2)
