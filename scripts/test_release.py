#!/usr/bin/env python3
"""Tests of scripts/release.py: the version, the tags and the notes from the changelog (#15)."""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import unittest
import unittest.mock
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import release  # noqa: E402

CHANGELOG = """# Changelog

Intro.

## [Unreleased]

### Added

- A new thing.

## [1.1.0] - 2026-12-31

### Fixed

- A fixed thing.

## [1.0.0] - 2026-12-30

[1.1.0]: https://example.com/compare/1.0.0...1.1.0
[1.0.0]: https://example.com/releases/tag/1.0.0
"""


class VersionTests(unittest.TestCase):
    def test_a_semantic_version_is_read(self) -> None:
        self.assertEqual(release.parse_version("1.0.0"), (1, 0, 0))
        self.assertEqual(release.parse_version("12.0.34"), (12, 0, 34))

    def test_a_prefix_a_leading_zero_and_a_suffix_are_refused(self) -> None:
        for text in ("v1.0.0", "0.1", "0.01.0", "1.0.0-beta", "1.0.0\n", "", "1.2.3.4"):
            with self.subTest(text=text), self.assertRaises(release.ReleaseError):
                release.parse_version(text)

    def test_a_version_must_be_greater_than_every_other_version_tag(self) -> None:
        release.check_newer("1.0.0", [])
        release.check_newer("1.10.0", ["1.9.0", "1.2.5", "not-a-version"])
        with self.assertRaises(release.ReleaseError):
            release.check_newer("1.1.0", ["1.10.0"])
        with self.assertRaises(release.ReleaseError):
            release.check_newer("1.1.0", ["1.1.0", "1.2.1"])

    def test_the_tag_of_the_version_itself_is_not_counted(self) -> None:
        release.check_newer("1.1.0", ["1.0.0", "1.1.0"])


class NotesTests(unittest.TestCase):
    def test_a_release_reads_the_section_of_its_version_without_the_links(self) -> None:
        self.assertEqual(release.notes(CHANGELOG, "1.1.0", dry_run=False), "### Fixed\n\n- A fixed thing.\n")

    def test_a_release_without_its_section_is_refused(self) -> None:
        with self.assertRaises(release.ReleaseError):
            release.notes(CHANGELOG, "0.3.0", dry_run=False)

    def test_a_dry_run_reads_the_unreleased_section_when_the_version_has_none(self) -> None:
        self.assertEqual(release.notes(CHANGELOG, "0.3.0", dry_run=True), "### Added\n\n- A new thing.\n")

    def test_a_dry_run_prefers_the_section_of_the_version(self) -> None:
        self.assertEqual(release.notes(CHANGELOG, "1.1.0", dry_run=True), "### Fixed\n\n- A fixed thing.\n")

    def test_an_empty_section_is_refused(self) -> None:
        with self.assertRaises(release.ReleaseError):
            release.notes(CHANGELOG, "1.0.0", dry_run=False)
        with self.assertRaises(release.ReleaseError):
            release.notes("## [Unreleased]\n", "1.0.0", dry_run=True)

    def test_a_section_without_its_date_is_refused(self) -> None:
        with self.assertRaises(release.ReleaseError):
            release.notes("## [1.0.0]\n\n- A thing.\n", "1.0.0", dry_run=False)

    def test_two_sections_of_one_version_are_refused(self) -> None:
        twice = "## [1.0.0] - 2026-12-30\n\n- One.\n\n## [1.0.0] - 2026-12-31\n\n- Two.\n"
        with self.assertRaises(release.ReleaseError):
            release.notes(twice, "1.0.0", dry_run=False)

    def test_the_changelog_of_the_repository_gives_notes_for_a_dry_run(self) -> None:
        changelog = (Path(__file__).resolve().parent.parent / "CHANGELOG.md").read_text(encoding="utf-8")
        self.assertTrue(release.notes(changelog, "1.0.0", dry_run=True).strip())


class DocumentTests(unittest.TestCase):
    """A tracked document that says the package has no release fails the check (#55)."""

    def repository(self, files: dict[str, str]) -> Path:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        root = Path(folder.name)
        subprocess.run(["git", "init", "-q"], cwd=root, check=True, env=TagRehearsalTests.ENV)
        for name, text in files.items():
            (root / name).parent.mkdir(parents=True, exist_ok=True)
            (root / name).write_text(text, encoding="utf-8")
        subprocess.run(["git", "add", "-A"], cwd=root, check=True, env=TagRehearsalTests.ENV)
        return root

    def test_a_sentence_that_says_no_release_exists_fails(self) -> None:
        root = self.repository({
            "README.md": "# Title\n\nThe package has no release yet, so until\n`1.0.0` exists, depend on the `main` branch.\n",
            "Sources/Pkg.docc/GettingStarted.md": "The first release, `1.0.0`, is not\npublished yet.\n",
        })
        claims = release.unreleased_claims(root)
        self.assertEqual(claims, [
            "README.md:3: has no release",
            "README.md:4: depend on the `main` branch",
            "Sources/Pkg.docc/GettingStarted.md:1: not published",
        ])
        with self.assertRaisesRegex(release.ReleaseError, "no release"):
            release.check_documents(root)

    def test_the_history_and_untracked_files_are_not_read(self) -> None:
        root = self.repository({
            "docs/decisions.md": "The package has no release yet.\n",
            "docs/research/2026-12-note.md": "No release exists yet.\n",
            "README.md": "The script makes no tag and no release.\n",
        })
        (root / "draft.md").write_text("The package has no release yet.\n", encoding="utf-8")
        self.assertEqual(release.unreleased_claims(root), [])
        release.check_documents(root)

    def test_the_documents_of_the_repository_say_no_release_is_missing(self) -> None:
        self.assertEqual(release.unreleased_claims(Path(__file__).resolve().parent.parent), [])


class TagRehearsalTests(unittest.TestCase):
    """The tag path of the Release workflow, rehearsed in throwaway local repositories (#50).

    No tag reaches GitHub: each test makes a remote and a clone in a temporary folder. The tags are
    annotated but not signed, because GitHub, not this step, verifies the signature.
    """

    ENV = {
        **os.environ,
        "GIT_CONFIG_GLOBAL": os.devnull,
        "GIT_CONFIG_NOSYSTEM": "1",
        "GIT_AUTHOR_NAME": "Release Test",
        "GIT_AUTHOR_EMAIL": "release-test@example.com",
        "GIT_COMMITTER_NAME": "Release Test",
        "GIT_COMMITTER_EMAIL": "release-test@example.com",
    }

    def git(self, cwd: Path, *arguments: str) -> None:
        subprocess.run(["git", *arguments], cwd=cwd, env=self.ENV, check=True, capture_output=True)

    def clone_of_a_remote_tagged(self, folder: Path, *, annotated: bool) -> Path:
        remote, clone = folder / "remote", folder / "clone"
        remote.mkdir()
        self.git(remote, "init", "-q", "-b", "main")
        self.git(remote, "commit", "-q", "--allow-empty", "--no-gpg-sign", "-m", "first")
        if annotated:
            self.git(remote, "tag", "-a", "--no-sign", "-m", "1.0.0", "1.0.0")
        else:
            self.git(remote, "tag", "--no-sign", "1.0.0")
        self.git(folder, "clone", "-q", str(remote), str(clone))
        return clone

    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name)
        patcher = unittest.mock.patch.dict(os.environ, self.ENV)
        patcher.start()
        self.addCleanup(patcher.stop)

    def test_an_annotated_tag_passes_and_gives_its_object(self) -> None:
        clone = self.clone_of_a_remote_tagged(self.folder, annotated=True)
        object_id = release.annotated_tag("1.0.0", cwd=clone)
        commit = subprocess.run(["git", "rev-parse", "HEAD"], cwd=clone, capture_output=True, text=True).stdout
        self.assertRegex(object_id, r"^[0-9a-f]{40}$")
        self.assertNotEqual(object_id, commit.strip())

    def test_a_lightweight_tag_left_by_the_checkout_is_fetched_again(self) -> None:
        clone = self.clone_of_a_remote_tagged(self.folder, annotated=True)
        # What an older checkout left: a lightweight tag of the same name on the same commit.
        self.git(clone, "tag", "-f", "--no-sign", "1.0.0", "HEAD")
        self.assertEqual(len(release.annotated_tag("1.0.0", cwd=clone)), 40)

    def test_a_lightweight_tag_on_the_remote_is_refused(self) -> None:
        clone = self.clone_of_a_remote_tagged(self.folder, annotated=False)
        with self.assertRaisesRegex(release.ReleaseError, "not an annotated"):
            release.annotated_tag("1.0.0", cwd=clone)

    def test_a_tag_the_remote_lacks_is_refused(self) -> None:
        clone = self.clone_of_a_remote_tagged(self.folder, annotated=True)
        with self.assertRaisesRegex(release.ReleaseError, "could not be fetched"):
            release.annotated_tag("9.9.9", cwd=clone)


class MeasurementTests(unittest.TestCase):
    """The published numbers must be of the released sources (#57), in a throwaway repository."""

    ENV = TagRehearsalTests.ENV
    git = TagRehearsalTests.git
    setUp = TagRehearsalTests.setUp

    def repository_measured(self) -> Path:
        repository = self.folder / "repository"
        (repository / "Sources" / "MacDatePicker").mkdir(parents=True)
        (repository / "docs").mkdir()
        self.git(repository, "init", "-q", "-b", "main")
        (repository / "Sources" / "MacDatePicker" / "A.swift").write_text("let a = 1\n")
        self.git(repository, "add", "-A")
        self.git(repository, "commit", "-q", "--no-gpg-sign", "-m", "sources")
        commit = subprocess.run(
            ["git", "rev-parse", "--short", "HEAD"], cwd=repository, capture_output=True, text=True, check=True
        ).stdout.strip()
        (repository / "docs" / "measurements.json").write_text(f'{{"environment": {{"commit": "{commit}"}}}}\n')
        self.git(repository, "add", "-A")
        self.git(repository, "commit", "-q", "--no-gpg-sign", "-m", "measurements")
        return repository

    def test_numbers_of_the_current_sources_pass(self) -> None:
        repository = self.repository_measured()
        (repository / "README.md").write_text("words\n")
        self.git(repository, "add", "-A")
        self.git(repository, "commit", "-q", "--no-gpg-sign", "-m", "docs only")
        release.check_measurements(cwd=repository)

    def test_a_later_change_of_the_sources_is_refused(self) -> None:
        repository = self.repository_measured()
        (repository / "Sources" / "MacDatePicker" / "A.swift").write_text("let a = 2\n")
        self.git(repository, "commit", "-q", "--no-gpg-sign", "-am", "change")
        with self.assertRaisesRegex(release.ReleaseError, "1 later commits change the sources"):
            release.check_measurements(cwd=repository)

    def test_a_file_without_a_commit_is_refused(self) -> None:
        repository = self.repository_measured()
        (repository / "docs" / "measurements.json").write_text("{}\n")
        with self.assertRaisesRegex(release.ReleaseError, "names no measured commit"):
            release.check_measurements(cwd=repository)


if __name__ == "__main__":
    unittest.main()
