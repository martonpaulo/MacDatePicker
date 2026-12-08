#!/usr/bin/env python3
"""Tests of scripts/doc_examples_check.py: each swift block of a document has a copy in the tests (#56)."""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import doc_examples_check as check  # noqa: E402

TESTS = """import MacDatePicker
import SwiftUI

private struct EventForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker("Start", selection: $start)
    }
}
"""

COPIED = """# Article

```swift
import MacDatePicker

struct EventForm: View {
    @State private var start = Date.now
    var body: some View {
        MacDatePicker("Start", selection: $start)
    }
}
```
"""

CHANGED = COPIED.replace('"Start"', '"Begin"')

MANIFEST = """```swift
.package(url: "https://example.com/Package", from: "0.1.0"),
```
"""

WRAPPED_MANIFEST = """```swift
.package(
    url: "https://example.com/Package",
    from: "0.1.0"
),
```
"""

ARTICLE = "Sources/MacDatePicker/MacDatePicker.docc/Article.md"


class DocExamplesCheckTests(unittest.TestCase):
    def run_check(self, files: dict[str, str], known: dict[str, int] | None = None) -> list[str]:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for name, text in {str(check.TESTS): TESTS, **files}.items():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_text(text, encoding="utf-8")
            return check.check(root, known or {})

    def test_a_copied_block_passes_with_other_indentation_imports_and_access(self) -> None:
        self.assertEqual(self.run_check({ARTICLE: COPIED, "README.md": COPIED}), [])

    def test_a_block_changed_only_in_the_document_fails(self) -> None:
        errors = self.run_check({ARTICLE: CHANGED})
        self.assertEqual(len(errors), 1)
        self.assertIn("Article.md: 1 swift block(s) with no copy", errors[0])
        self.assertIn("line 3", errors[0])

    def test_a_readme_block_is_read_too(self) -> None:
        self.assertEqual(len(self.run_check({"README.md": CHANGED})), 1)

    def test_a_manifest_excerpt_needs_no_copy(self) -> None:
        self.assertEqual(self.run_check({"README.md": MANIFEST}), [])

    def test_a_manifest_excerpt_wrapped_over_lines_needs_no_copy(self) -> None:
        self.assertEqual(self.run_check({"README.md": WRAPPED_MANIFEST}), [])

    def test_a_known_count_allows_that_many_and_asks_to_lower_it(self) -> None:
        self.assertEqual(self.run_check({ARTICLE: CHANGED}, {ARTICLE: 1}), [])
        errors = self.run_check({ARTICLE: COPIED}, {ARTICLE: 1})
        self.assertEqual(len(errors), 1)
        self.assertIn("lower its count", errors[0])

    def test_a_missing_test_file_is_an_error(self) -> None:
        with tempfile.TemporaryDirectory() as folder, self.assertRaises(FileNotFoundError):
            check.check(Path(folder), {})


if __name__ == "__main__":
    unittest.main()
