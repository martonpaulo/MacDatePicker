#!/usr/bin/env python3
"""Tests of scripts/import_check.py: the rules target imports only Foundation, in every form (#63)."""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import import_check  # noqa: E402


class ImportCheckTests(unittest.TestCase):
    def run_check(self, files: dict[str, str]) -> list[str]:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for name, text in files.items():
                path = root / import_check.RULES / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(text, encoding="utf-8")
            return import_check.check(root)

    def test_foundation_alone_passes_in_every_form(self) -> None:
        text = "import Foundation\n@preconcurrency import Foundation\ninternal import struct Foundation.Date\n"
        self.assertEqual(self.run_check({"Rule.swift": text}), [])

    def test_each_form_of_another_import_fails(self) -> None:
        forms = [
            "import AppKit",
            "internal import AppKit",
            "public import SwiftUI",
            "@preconcurrency import Dispatch",
            "@_exported import Combine",
            "    import Observation",
            "import class AppKit.NSView",
        ]
        for form in forms:
            with self.subTest(form=form):
                errors = self.run_check({"Rule.swift": f"import Foundation\n{form}\n"})
                self.assertEqual(len(errors), 1)
                self.assertIn("Rule.swift:2", errors[0])

    def test_a_file_in_a_subfolder_is_read(self) -> None:
        errors = self.run_check({"Month/Grid.swift": "import AppKit\n"})
        self.assertEqual(errors, ["Sources/MacDatePickerKit/Month/Grid.swift:1 imports AppKit; it may import only Foundation"])

    def test_a_comment_and_a_name_that_holds_import_pass(self) -> None:
        text = "import Foundation\n// import AppKit\nlet importance = 1\n"
        self.assertEqual(self.run_check({"Rule.swift": text}), [])

    def test_the_repository_passes(self) -> None:
        root = Path(__file__).resolve().parent.parent
        self.assertEqual(import_check.check(root), [])


if __name__ == "__main__":
    unittest.main()
