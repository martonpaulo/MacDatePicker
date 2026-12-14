#!/usr/bin/env python3
"""Tests of scripts/capture_check.py: no Swift file names a screen-capture API (#178)."""

from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import capture_check as check  # noqa: E402


class Rules(unittest.TestCase):
    def test_each_capture_api_is_refused_with_its_line(self) -> None:
        for api in check.APIS:
            with self.subTest(api=api):
                errors = check.check("Probe.swift", f"import AppKit\nlet picture = {api}(nil)\n")
                self.assertEqual(len(errors), 1)
                self.assertTrue(errors[0].startswith(f"Probe.swift:2: names {api},"), errors[0])

    def test_an_import_of_screen_capture_kit_is_refused(self) -> None:
        self.assertEqual(len(check.check("Probe.swift", "import ScreenCaptureKit\n")), 1)

    def test_a_name_that_starts_with_an_api_counts_and_the_offscreen_drawing_passes(self) -> None:
        text = "view.cacheDisplay(in: view.bounds, to: bitmap)\nlet output: SCStreamOutput\nlet notSCStream = 2\n"
        errors = check.check("DemoBitmap.swift", text)
        self.assertEqual(len(errors), 1)
        self.assertTrue(errors[0].startswith("DemoBitmap.swift:2: names SCStream,"), errors[0])


class Checkout(unittest.TestCase):
    def run_check(self, root: Path) -> subprocess.CompletedProcess:
        script = Path(__file__).resolve().parent / "capture_check.py"
        return subprocess.run([sys.executable, str(script), "--root", str(root)], capture_output=True, text=True, check=False)

    def test_a_probe_under_a_checked_folder_fails_and_one_elsewhere_or_in_a_build_folder_passes(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "Tools" / "Sources").mkdir(parents=True)
            (root / "Tools" / ".build").mkdir()
            (root / "Tools" / ".build" / "Built.swift").write_text("CGWindowListCreateImage(.zero)\n")
            (root / "Probe.swift").write_text("CGWindowListCreateImage(.zero)\n")
            (root / "Tools" / "Sources" / "Clean.swift").write_text("let size = 1\n")
            self.assertEqual(self.run_check(root).returncode, 0)
            (root / "Tools" / "Sources" / "Focus.swift").write_text("import ScreenCaptureKit\n")
            result = self.run_check(root)
            self.assertEqual(result.returncode, 1)
            self.assertIn("Tools/Sources/Focus.swift:1: names ScreenCaptureKit", result.stderr)

    def test_the_repository_passes(self) -> None:
        result = self.run_check(Path(__file__).resolve().parent.parent)
        self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == "__main__":
    unittest.main()
