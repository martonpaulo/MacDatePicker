#!/usr/bin/env python3
"""Tests of scripts/comparison.py: one package's result, the table and its staleness check (#151)."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import comparison  # noqa: E402

ROW = {"id": "sample", "name": "Sample", "repository": "example/sample", "platform": "iOS", "shows": "One view",
       "version": "1.2.3", "revision": "abc"}
SIZES = {"without_binary_bytes": 50_000, "with_binary_bytes": 350_600, "without_other_bytes": 1_000,
         "with_other_bytes": 5_000}
ENVIRONMENT = {"run": "https://example.com/run/1", "macos": "27.2", "xcode": "Xcode 27.2", "swift": "Swift 6.4.2"}
PAGE = f"# Growth\n\n{comparison.START}\n{comparison.END}\n\nAfter.\n"


def data() -> dict:
    failed = comparison.part(ROW | {"id": "broken", "name": "Broken"}, None, "the sample\ndid not build", None)
    return {"environment": dict(ENVIRONMENT), "packages": [comparison.part(ROW, dict(SIZES), None, None), failed]}


class PartTests(unittest.TestCase):
    def test_growth_counts_the_executable_and_the_other_files(self) -> None:
        result = comparison.part(ROW, dict(SIZES), None, None)
        self.assertEqual(result["growth_bytes"], 304_600)
        self.assertEqual(result["other_growth_bytes"], 4_000)

    def test_a_failed_package_has_a_reason_and_no_number(self) -> None:
        result = comparison.part(ROW, None, "the sample\ndid not build", None)
        self.assertEqual(result["not_measured"], "the sample did not build")
        self.assertNotIn("growth_bytes", result)

    def test_an_app_of_no_bytes_is_refused(self) -> None:
        with self.assertRaises(comparison.ComparisonError):
            comparison.part(ROW, SIZES | {"with_binary_bytes": 0}, None, None)

    def test_a_failure_with_no_reason_is_refused(self) -> None:
        with self.assertRaises(comparison.ComparisonError):
            comparison.part(ROW, None, " ", None)

    def test_every_listed_package_names_its_sample_files(self) -> None:
        folder = comparison.PACKAGES.parent
        for row in comparison.packages():
            if "revision" not in row:
                continue
            self.assertTrue((folder / "samples" / f"{row['id']}.swift").is_file(), row["id"])
            self.assertTrue((folder / "baselines" / f"{row['baseline']}.swift").is_file(), row["id"])
            self.assertRegex(row["revision"], "^[0-9a-f]{40}$")

    def test_a_package_with_no_part_is_not_measured(self) -> None:
        merged = comparison.merge([], dict(ENVIRONMENT))
        self.assertEqual(len(merged["packages"]), len(comparison.packages()))
        self.assertTrue(all("not_measured" in row for row in merged["packages"]))


class PageTests(unittest.TestCase):
    def test_the_table_reads_bytes_and_decimal_kilobytes(self) -> None:
        rendered = comparison.render(data())
        self.assertIn("| [Sample](https://github.com/example/sample) | `1.2.3` | iOS | One view | 304,600 | 305 |", rendered)
        self.assertIn("| not measured | not measured |", rendered)
        self.assertIn("- Broken was not measured: the sample did not build", rendered)
        self.assertIn("- Sample: 4,000 bytes of its growth are resource files", rendered)
        self.assertIn("(https://example.com/run/1)", rendered)

    def test_a_commit_is_shown_in_its_short_form(self) -> None:
        commit = comparison.part(ROW, dict(SIZES), None, "0123456789abcdef0123456789abcdef01234567")
        rendered = comparison.render({"environment": dict(ENVIRONMENT), "packages": [commit]})
        self.assertIn("| `0123456` |", rendered)

    def test_check_fails_on_a_stale_page_and_passes_on_a_written_one(self) -> None:
        self.assertIsNone(comparison.check(None, None))
        self.assertIsNotNone(comparison.check(PAGE, data()))
        written = comparison.replaced(PAGE, comparison.render(data()))
        self.assertIsNone(comparison.check(written, data()))
        self.assertTrue(written.endswith("\n\nAfter.\n"))
        self.assertIsNotNone(comparison.check(written.replace("304,600", "1"), data()))
        self.assertIsNotNone(comparison.check(None, data()))


if __name__ == "__main__":
    unittest.main()
