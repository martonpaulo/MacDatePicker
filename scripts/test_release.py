#!/usr/bin/env python3
"""Tests of scripts/release.py: the version, the tags and the notes from the changelog (#15)."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import release  # noqa: E402

CHANGELOG = """# Changelog

Intro.

## [Unreleased]

### Added

- A new thing.

## [0.2.0] - 2026-12-31

### Fixed

- A fixed thing.

## [0.1.0] - 2026-12-30

[0.2.0]: https://example.com/compare/0.1.0...0.2.0
[0.1.0]: https://example.com/releases/tag/0.1.0
"""


class VersionTests(unittest.TestCase):
    def test_a_semantic_version_is_read(self) -> None:
        self.assertEqual(release.parse_version("0.1.0"), (0, 1, 0))
        self.assertEqual(release.parse_version("12.0.34"), (12, 0, 34))

    def test_a_prefix_a_leading_zero_and_a_suffix_are_refused(self) -> None:
        for text in ("v0.1.0", "0.1", "0.01.0", "0.1.0-beta", "0.1.0\n", "", "1.2.3.4"):
            with self.subTest(text=text), self.assertRaises(release.ReleaseError):
                release.parse_version(text)

    def test_a_version_must_be_greater_than_every_other_version_tag(self) -> None:
        release.check_newer("0.1.0", [])
        release.check_newer("0.10.0", ["0.9.0", "0.2.5", "not-a-version"])
        with self.assertRaises(release.ReleaseError):
            release.check_newer("0.2.0", ["0.10.0"])
        with self.assertRaises(release.ReleaseError):
            release.check_newer("0.2.0", ["0.2.0", "0.2.1"])

    def test_the_tag_of_the_version_itself_is_not_counted(self) -> None:
        release.check_newer("0.2.0", ["0.1.0", "0.2.0"])


class NotesTests(unittest.TestCase):
    def test_a_release_reads_the_section_of_its_version_without_the_links(self) -> None:
        self.assertEqual(release.notes(CHANGELOG, "0.2.0", dry_run=False), "### Fixed\n\n- A fixed thing.\n")

    def test_a_release_without_its_section_is_refused(self) -> None:
        with self.assertRaises(release.ReleaseError):
            release.notes(CHANGELOG, "0.3.0", dry_run=False)

    def test_a_dry_run_reads_the_unreleased_section_when_the_version_has_none(self) -> None:
        self.assertEqual(release.notes(CHANGELOG, "0.3.0", dry_run=True), "### Added\n\n- A new thing.\n")

    def test_a_dry_run_prefers_the_section_of_the_version(self) -> None:
        self.assertEqual(release.notes(CHANGELOG, "0.2.0", dry_run=True), "### Fixed\n\n- A fixed thing.\n")

    def test_an_empty_section_is_refused(self) -> None:
        with self.assertRaises(release.ReleaseError):
            release.notes(CHANGELOG, "0.1.0", dry_run=False)
        with self.assertRaises(release.ReleaseError):
            release.notes("## [Unreleased]\n", "0.1.0", dry_run=True)

    def test_a_section_without_its_date_is_refused(self) -> None:
        with self.assertRaises(release.ReleaseError):
            release.notes("## [0.1.0]\n\n- A thing.\n", "0.1.0", dry_run=False)

    def test_two_sections_of_one_version_are_refused(self) -> None:
        twice = "## [0.1.0] - 2026-12-30\n\n- One.\n\n## [0.1.0] - 2026-12-31\n\n- Two.\n"
        with self.assertRaises(release.ReleaseError):
            release.notes(twice, "0.1.0", dry_run=False)

    def test_the_changelog_of_the_repository_gives_notes_for_a_dry_run(self) -> None:
        changelog = (Path(__file__).resolve().parent.parent / "CHANGELOG.md").read_text(encoding="utf-8")
        self.assertTrue(release.notes(changelog, "0.1.0", dry_run=True).strip())


if __name__ == "__main__":
    unittest.main()
