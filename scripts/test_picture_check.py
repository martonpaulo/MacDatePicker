#!/usr/bin/env python3
"""Tests of scripts/picture_check.py: the tree holds only the README's pictures, few and light (#152)."""

from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import picture_check as check  # noqa: E402

LIGHT = check.FILE_LIMIT // 2


class Rules(unittest.TestCase):
    def test_the_readme_pictures_within_every_limit_pass(self) -> None:
        sizes = {f"docs/readme/picture-{index}-{mode}.webp": LIGHT
                 for index in range(check.COUNT_LIMIT // 2) for mode in ("light", "dark")}
        sizes |= {"README.md": check.TOTAL_LIMIT, "Sources/MacDatePicker/Control.swift": check.TOTAL_LIMIT}
        self.assertEqual(check.check(sizes), [])

    def test_a_picture_outside_the_readme_folder_is_refused(self) -> None:
        errors = check.check({"docs/screen-round/01-styles-light.png": 1, "docs/readme.png": 1, "Capture.PNG": 1})
        self.assertEqual(len(errors), 3)
        self.assertIn("docs/screen-round/01-styles-light.png: a picture outside docs/readme/", errors[2])

    def test_a_picture_over_the_file_limit_is_refused_and_one_at_it_passes(self) -> None:
        pair = {"docs/readme/hero-light.png": check.FILE_LIMIT, "docs/readme/hero-dark.png": 1}
        self.assertEqual(check.check(pair), [])
        pair["docs/readme/hero-light.png"] += 1
        self.assertEqual(check.check(pair), ["docs/readme/hero-light.png: 80,001 bytes, over the 80,000 of one picture"])

    def test_one_picture_more_than_the_count_is_refused(self) -> None:
        sizes = {f"docs/readme/picture-{index}-{mode}.png": 1
                 for index in range(check.COUNT_LIMIT // 2 + 1) for mode in ("light", "dark")}
        self.assertEqual(check.check(sizes), ["docs/readme/: 14 pictures, over the 12 the README may show"])

    def test_a_folder_over_its_total_is_refused_and_one_at_it_passes(self) -> None:
        each = check.TOTAL_LIMIT // 10
        sizes = {f"docs/readme/picture-{index}-{mode}.png": each for index in range(5) for mode in ("light", "dark")}
        self.assertEqual(check.check(sizes), [])
        sizes["docs/readme/picture-0-dark.png"] += 1
        self.assertEqual(check.check(sizes), ["docs/readme/: 600,001 bytes in all, over the 600,000 of the folder"])


    def test_a_picture_with_no_twin_or_no_mode_in_its_name_is_refused(self) -> None:
        self.assertEqual(check.check({"docs/readme/hero-light.webp": 1, "docs/readme/hero-dark.png": 1}), [])
        self.assertEqual(check.check({"docs/readme/hero-light.png": 1}), ["docs/readme/hero-light: no dark twin beside it"])
        self.assertEqual(check.check({"docs/readme/hero-dark.png": 1}), ["docs/readme/hero-dark: no light twin beside it"])
        self.assertEqual(check.check({"docs/readme/hero.png": 1}),
                         ["docs/readme/hero: a README picture is named <name>-light or <name>-dark"])


class Checkout(unittest.TestCase):
    def run_check(self, root: Path) -> subprocess.CompletedProcess:
        script = Path(__file__).resolve().parent / "picture_check.py"
        return subprocess.run([sys.executable, str(script), "--root", str(root)], capture_output=True, text=True, check=False)

    def test_only_tracked_files_are_read(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            self.assertEqual(self.run_check(root).returncode, 2)
            subprocess.run(["git", "init", "-q", str(root)], check=True)
            (root / "docs" / "readme").mkdir(parents=True)
            (root / "docs" / "readme" / "hero-light.png").write_bytes(b"x")
            (root / "docs" / "readme" / "hero-dark.png").write_bytes(b"x")
            (root / "capture.png").write_bytes(b"x")
            subprocess.run(["git", "-C", str(root), "add", "docs/readme"], check=True)
            self.assertEqual(self.run_check(root).returncode, 0)
            subprocess.run(["git", "-C", str(root), "add", "capture.png"], check=True)
            result = self.run_check(root)
            self.assertEqual(result.returncode, 1)
            self.assertIn("capture.png: a picture outside docs/readme/", result.stderr)


if __name__ == "__main__":
    unittest.main()
