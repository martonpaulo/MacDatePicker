#!/usr/bin/env python3
"""Fail when the rules target imports a module other than Foundation (#63).

`Sources/MacDatePickerKit` builds and tests on Linux, so it imports Foundation and nothing else
(docs/architecture.md › Patterns). This reads every Swift file under it, in subfolders too, and
every form of an import: indented, with an attribute (`@preconcurrency`, `@_exported`), with an
access level (`internal import`, `public import`) and with a kind (`import struct Foundation.Date`).
The module is the first part of the imported name.

  import_check.py [--root DIR]

Exit status: 0 only Foundation is imported, 1 another module is (each file and line printed).
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

RULES = Path("Sources/MacDatePickerKit")
ALLOWED = {"Foundation"}
IMPORT = re.compile(
    r"^\s*(?:@\w+(?:\([^)]*\))?\s+)*"
    r"(?:(?:public|package|internal|fileprivate|private)\s+)?"
    r"import\s+(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?"
    r"(?P<module>[A-Za-z_]\w*)"
)


def imports(text: str) -> list[tuple[int, str]]:
    """Each imported module with its line number."""
    found = []
    for number, line in enumerate(text.splitlines(), start=1):
        match = IMPORT.match(line)
        if match:
            found.append((number, match.group("module")))
    return found


def check(root: Path) -> list[str]:
    errors = []
    for path in sorted((root / RULES).rglob("*.swift")):
        for number, module in imports(path.read_text(encoding="utf-8")):
            if module not in ALLOWED:
                errors.append(f"{path.relative_to(root).as_posix()}:{number} imports {module}; it may import only Foundation")
    return errors


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    args = parser.parse_args(argv)
    if not (args.root / RULES).is_dir():
        print(f"import-check: {args.root / RULES} is missing", file=sys.stderr)
        return 1
    errors = check(args.root)
    for line in errors:
        print(f"import-check: {line}", file=sys.stderr)
    if errors:
        return 1
    print("import-check: ok", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
