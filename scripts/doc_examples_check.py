#!/usr/bin/env python3
"""Fail when a `swift` block of the README or of the DocC catalog has no copy in the tests (#56).

`Tests/MacDatePickerTests/DocumentationExampleTests.swift` holds a copy of each code example, so the
compiler checks it against the public API. This check finds an example that was changed in a
document and not in that file, or added to a document with no copy.

A block matches when its lines, each stripped of its indentation and of a leading `private ` or
`fileprivate `, with empty lines, comments of their own line and `import` lines left out, appear in
the same order and next to each other in the test file, read the same way. A `Package.swift`
excerpt (a block with `.package(url:`) is the one kind of block with no copy: the test target
cannot compile a manifest.

  doc_examples_check.py [--root DIR]

Exit status: 0 every document is within its count, 1 one is not (each printed), 2 the test file is missing.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

TESTS = Path("Tests/MacDatePickerTests/DocumentationExampleTests.swift")
DOCUMENTS = ("README.md", "Sources/MacDatePicker/MacDatePicker.docc/*.md")
FENCE = re.compile(r"^```swift[ \t]*\n(.*?)^```[ \t]*$", re.MULTILINE | re.DOTALL)
ACCESS = re.compile(r"^(?:private|fileprivate) ")
SKIPPED = re.compile(r"^(?://|import )")
MANIFEST = ".package(url:"
# shortcut: the samples of TimeZones.md were written before their copies; upgrade by copying them
# into DocumentationExampleTests.swift (a Swift change, #56) and lowering the count to 0. A
# document may have at most this many blocks with no copy, and a lower count must be written here.
KNOWN = {"Sources/MacDatePicker/MacDatePicker.docc/TimeZones.md": 6}


def lines(code: str) -> list[str]:
    """The lines of code that must match, without indentation or a leading access modifier."""
    stripped = (line.strip() for line in code.splitlines())
    return [ACCESS.sub("", line) for line in stripped if line and not SKIPPED.match(line)]


def contains(haystack: list[str], needle: list[str]) -> bool:
    width = len(needle)
    return any(haystack[start : start + width] == needle for start in range(len(haystack) - width + 1))


def blocks(text: str) -> list[tuple[int, str]]:
    """Each swift block with the line number of its opening fence."""
    return [(text.count("\n", 0, match.start()) + 1, match.group(1)) for match in FENCE.finditer(text)]


def check(root: Path, known: dict[str, int] = KNOWN) -> list[str]:
    """One error line for each document over its known count of blocks with no copy, or under it."""
    tests = root / TESTS
    if not tests.is_file():
        raise FileNotFoundError(tests)
    copies = lines(tests.read_text(encoding="utf-8"))
    errors = []
    for pattern in DOCUMENTS:
        for document in sorted(root.glob(pattern)):
            name = document.relative_to(root).as_posix()
            missing = [
                number
                for number, code in blocks(document.read_text(encoding="utf-8"))
                if MANIFEST not in code and lines(code) and not contains(copies, lines(code))
            ]
            allowed = known.get(name, 0)
            if len(missing) > allowed:
                places = ", ".join(f"line {number}" for number in missing)
                errors.append(f"{name}: {len(missing)} swift block(s) with no copy in {TESTS}, at most {allowed} ({places})")
            elif len(missing) < allowed:
                errors.append(f"{name}: {len(missing)} swift block(s) with no copy; lower its count in KNOWN from {allowed}")
    return errors


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    args = parser.parse_args(argv)
    try:
        missing = check(args.root)
    except FileNotFoundError as error:
        print(f"doc-examples: {error} is missing", file=sys.stderr)
        return 2
    for line in missing:
        print(f"doc-examples: {line}", file=sys.stderr)
    if missing:
        return 1
    print("doc-examples: ok", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
