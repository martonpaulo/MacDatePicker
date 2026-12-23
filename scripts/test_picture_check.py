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
        sizes = {f"docs/readme/picture-{index}-light.webp": LIGHT for index in range(check.COUNT_LIMIT)}
        sizes |= {"README.md": check.TOTAL_LIMIT, "Sources/MacDatePicker/Control.swift": check.TOTAL_LIMIT}
        self.assertEqual(check.check(sizes), [])

    def test_a_picture_outside_the_readme_folder_is_refused(self) -> None:
        errors = check.check({"docs/screen-round/01-styles-light.png": 1, "docs/readme.png": 1, "Capture.PNG": 1})
        self.assertEqual(len(errors), 3)
        self.assertIn("docs/screen-round/01-styles-light.png: a picture outside docs/readme/", errors[2])

    def test_the_two_design_pictures_pass_within_their_own_limits_and_no_other_does(self) -> None:
        self.assertEqual(check.check({"design/social-card.jpg": 300_000, "design/icon.svg": check.FILE_LIMIT}), [])
        self.assertEqual(check.check({"design/social-card.jpg": 300_001}),
                         ["design/social-card.jpg: 300,001 bytes, over the 300,000 of one picture"])
        self.assertEqual(check.check({"design/icon.svg": check.FILE_LIMIT + 1}),
                         ["design/icon.svg: 80,001 bytes, over the 80,000 of one picture"])
        self.assertEqual(len(check.check({"design/other.png": 1, "design/social-card.png": 1})), 2)

    def test_an_icon_that_needs_a_font_is_refused_and_outlines_pass(self) -> None:
        self.assertEqual(check.icon_errors('<svg><path d="M0 0"/></svg>'), [])
        for svg in ("<svg><text>17</text></svg>", '<svg><g font-family="Inter"/></svg>', "<svg><style>@font-face{}</style></svg>"):
            self.assertEqual(len(check.icon_errors(svg)), 1, svg)

    def test_the_header_pictures_pass_outside_the_readme_count_and_no_other_file_of_the_folder_does(self) -> None:
        header = {name: 9_000 for name in check.HEADER}
        full = {f"docs/readme/picture-{index}-light.webp": LIGHT // 2 for index in range(check.COUNT_LIMIT)}
        self.assertEqual(check.check(header | full), [])
        self.assertEqual(check.check({"docs/readme/header/card.json": 1, "docs/readme/header/README.md": 1}), [])
        other = "docs/readme/header/other-light.svg"
        nested = "docs/readme/header/extra/documentation-light.svg"
        message = "not a picture the README header draws (HEADER); a capture is a workflow artifact, never a tracked file"
        self.assertEqual(check.check({other: 1, nested: 1}), [f"{nested}: {message}", f"{other}: {message}"])
        heavy = sorted(check.HEADER)[0]
        self.assertEqual(check.check({heavy: check.FILE_LIMIT + 1}), [f"{heavy}: 80,001 bytes, over the 80,000 of one picture"])

    def test_every_header_picture_is_one_the_readme_shows(self) -> None:
        readme = (Path(__file__).resolve().parent.parent / "README.md").read_text(encoding="utf-8")
        self.assertEqual([name for name in sorted(check.HEADER) if name not in readme], [])

    def test_a_picture_over_the_file_limit_is_refused_and_one_at_it_passes(self) -> None:
        one = {"docs/readme/hero-light.png": check.FILE_LIMIT}
        self.assertEqual(check.check(one), [])
        one["docs/readme/hero-light.png"] += 1
        self.assertEqual(check.check(one), ["docs/readme/hero-light.png: 80,001 bytes, over the 80,000 of one picture"])

    def test_one_picture_more_than_the_count_is_refused(self) -> None:
        sizes = {f"docs/readme/picture-{index}-light.png": 1 for index in range(check.COUNT_LIMIT + 1)}
        self.assertEqual(check.check(sizes), ["docs/readme/: 7 pictures, over the 6 the README may show"])

    def test_a_folder_over_its_total_is_refused_and_one_at_it_passes(self) -> None:
        each = check.TOTAL_LIMIT // 5
        sizes = {f"docs/readme/picture-{index}-light.png": each for index in range(5)}
        self.assertEqual(check.check(sizes), [])
        sizes["docs/readme/picture-0-light.png"] += 1
        self.assertEqual(check.check(sizes), ["docs/readme/: 300,001 bytes in all, over the 300,000 of the folder"])

    def test_a_dark_picture_is_refused_and_a_light_one_needs_no_twin(self) -> None:
        self.assertEqual(check.check({"docs/readme/hero-light.png": 1, "docs/readme/hero.webp": 1}), [])
        self.assertEqual(check.check({"docs/readme/hero-light.png": 1, "docs/readme/hero-dark.png": 1}),
                         ["docs/readme/hero-dark.png: a dark picture; the README shows the light one to every reader"])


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
            (root / "capture.png").write_bytes(b"x")
            subprocess.run(["git", "-C", str(root), "add", "docs/readme"], check=True)
            self.assertEqual(self.run_check(root).returncode, 0)
            (root / "design").mkdir()
            (root / check.ICON).write_text("<svg><text>17</text></svg>", encoding="utf-8")
            subprocess.run(["git", "-C", str(root), "add", "design"], check=True)
            self.assertIn("draw text as outlines", self.run_check(root).stderr)
            (root / check.ICON).write_text("<svg/>", encoding="utf-8")
            subprocess.run(["git", "-C", str(root), "add", "capture.png"], check=True)
            result = self.run_check(root)
            self.assertEqual(result.returncode, 1)
            self.assertIn("capture.png: a picture outside docs/readme/", result.stderr)


if __name__ == "__main__":
    unittest.main()
