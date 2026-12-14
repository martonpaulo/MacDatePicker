#!/usr/bin/env python3
"""Fail when a Swift file of the package, its tests or its tools names a screen-capture API (#178).

A process that captures the screen makes macOS ask for the Screen Recording permission. A probe or
test helper with a bundle identifier of its own has no grant, so the prompt reaches the owner of the
Mac with no context, hours after the run that caused it. A picture comes from the demo app's
offscreen drawing, or from `screencapture` started from the agent's own shell (`CONTRIBUTING.md`,
«Pictures»).

Every `.swift` file on disk under `Sources/`, `Tests/` and `Tools/` is read, tracked or not, so a
probe is refused before it is committed. Dot folders, such as a build folder, are left out.

    capture_check.py [--root DIR]

Exit status: 0 no file names such an API, 1 one does (each line printed).

shortcut: a word match per line, not a parser, so a name in a comment or a string counts too; no
file of the package needs to name these APIs, so a false match is renamed, never allowed.
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from pathlib import Path

FOLDERS = ("Sources", "Tests", "Tools")
# The APIs that capture the screen or ask for the right to: Core Graphics' window and display
# images and streams, and ScreenCaptureKit.
APIS = (
    "CGWindowListCreateImage",
    "CGWindowListCreateImageFromArray",
    "CGDisplayCreateImage",
    "CGDisplayCreateImageForRect",
    "CGDisplayStream",
    "CGRequestScreenCaptureAccess",
    "ScreenCaptureKit",
    "SCScreenshotManager",
    "SCStream",
    "SCShareableContent",
)
PATTERN = re.compile(r"\b(" + "|".join(sorted(APIS, key=len, reverse=True)) + r")\w*")


def swift_files(root: Path) -> list[Path]:
    """Each Swift file under the checked folders of ROOT, dot folders left out, in a stable order."""
    found = []
    for folder in FOLDERS:
        for parent, folders, files in os.walk(root / folder):
            folders[:] = sorted(name for name in folders if not name.startswith("."))
            found += [Path(parent) / name for name in sorted(files) if name.endswith(".swift")]
    return found


def check(name: str, text: str) -> list[str]:
    """One error line for each line of TEXT, the file NAME, that names a screen-capture API."""
    return [
        f"{name}:{number}: names {match.group(1)}, a screen-capture API that makes macOS ask for a permission"
        for number, line in enumerate(text.splitlines(), start=1)
        if (match := PATTERN.search(line))
    ]


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    root = parser.parse_args(argv).root
    errors = []
    for path in swift_files(root):
        errors += check(path.relative_to(root).as_posix(), path.read_text(encoding="utf-8", errors="replace"))
    for error in errors:
        print(f"capture-check: {error}", file=sys.stderr)
    if not errors:
        print("capture-check: ok")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
