"""Tests du lancement .exe par Kuilinga RunEXE, sans dépendance à Qt."""

import importlib.util
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
RUNNER_PATH = (
    ROOT
    / "packages/kuilinga-runerexe/files/usr/share/kuilinga-runerexe/runner.py"
)
SPEC = importlib.util.spec_from_file_location("runerexe_runner", RUNNER_PATH)
runner = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(runner)


class TestRunExeRunner(unittest.TestCase):
    def test_menu_launch_without_file_opens_empty_window(self):
        self.assertEqual(runner.parse_executable_args([]), "")

    def test_desktop_file_argument_is_accepted(self):
        path = "/home/user/Setup.exe"
        self.assertEqual(runner.parse_executable_args([path]), path)

    def test_legacy_open_option_remains_supported(self):
        path = "/home/user/Setup.exe"
        self.assertEqual(runner.parse_executable_args(["--open", path]), path)

    def test_launch_uses_argument_vector_and_executable_directory(self):
        with tempfile.TemporaryDirectory() as temporary:
            executable = Path(temporary) / "setup file.exe"
            executable.touch()
            with patch.object(runner.subprocess, "Popen") as popen:
                ok, message = runner.launch_executable(executable, wine_binary="/usr/bin/wine")

        self.assertTrue(ok)
        self.assertIn("Wine", message)
        command = popen.call_args.args[0]
        self.assertEqual(command, ["/usr/bin/wine", str(executable.resolve())])
        self.assertEqual(popen.call_args.kwargs["cwd"], str(executable.resolve().parent))
        self.assertTrue(popen.call_args.kwargs["start_new_session"])

    def test_launch_rejects_non_exe_without_running_commands(self):
        with tempfile.TemporaryDirectory() as temporary:
            executable = Path(temporary) / "notes.txt"
            executable.touch()
            with patch.object(runner.subprocess, "Popen") as popen:
                ok, message = runner.launch_executable(executable, wine_binary="/usr/bin/wine")

        self.assertFalse(ok)
        self.assertIn(".exe", message)
        popen.assert_not_called()

    def test_launch_rejects_missing_file(self):
        with patch.object(runner.subprocess, "Popen") as popen:
            ok, message = runner.launch_executable("/missing/setup.exe", wine_binary="/usr/bin/wine")

        self.assertFalse(ok)
        self.assertIn("n’existe pas", message)
        popen.assert_not_called()

    def test_launch_reports_missing_wine(self):
        with tempfile.TemporaryDirectory() as temporary:
            executable = Path(temporary) / "setup.exe"
            executable.touch()
            with patch.object(runner.shutil, "which", return_value=None):
                ok, message = runner.launch_executable(executable)

        self.assertFalse(ok)
        self.assertIn("Wine", message)

    def test_launch_does_not_use_a_shell(self):
        with tempfile.TemporaryDirectory() as temporary:
            executable = Path(temporary) / "$(touch marker).exe"
            executable.touch()
            with patch.object(runner.subprocess, "Popen") as popen:
                runner.launch_executable(executable, wine_binary="/usr/bin/wine")

        self.assertNotIn("shell", popen.call_args.kwargs)


if __name__ == "__main__":
    unittest.main(verbosity=2)
