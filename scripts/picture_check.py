#!/usr/bin/env python3
"""Fail when a tracked picture is heavy or outside the README's folder (#152).

Swift Package Manager clones the whole repository with its history, so every picture in Git weighs
on every app that adds the package, for ever. The only pictures in the tree are the README's, few
and light (owner, 2026-12-09). A capture is evidence: it stays a workflow artifact, or outside the
tree, and is never committed.

- A tracked picture is under `docs/readme/`, and nowhere else. Two files of `design/` are the
  exception, each with its own limit: the social card (300 KB, the limit of its standard) and the
  icon (#185). They are not the README's and do not count toward its folder.
- The icon draws its numbers as outlines: it has no text element and names no font, so every
  computer shows the same icon (#198).
- The README header's pictures are the files `readme_header.py` draws into `docs/readme/header/`
  (#197), named in `HEADER`, and no other file there. They are not the README's pictures: they
  do not count toward its six or its 300 KB, and a `-dark` name is the header's own theme pair.
  Each still weighs at most 80 KB.
- No other picture weighs more than 80 KB.
- `docs/readme/` holds at most 6 pictures, 300 KB in all.
- No picture there is a `-dark` one: the README shows the light picture to every reader, in any
  theme (owner, 2026-12-09, #1).

1 KB is 1,000 bytes. A picture is a file whose name ends in one of `SUFFIXES`.

  picture_check.py [--root DIR]

Exit status: 0 every rule holds, 1 one does not (each printed), 2 DIR is no Git checkout.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

FOLDER = "docs/readme/"
HEADER_FOLDER = "docs/readme/header/"
KB = 1000
FILE_LIMIT = 80 * KB
TOTAL_LIMIT = 300 * KB
COUNT_LIMIT = 6
DARK = "-dark"
# The two pictures that GitHub and the portfolio read from `design/`, each with its own limit (#185).
ICON = "design/icon.svg"
DESIGN = {"design/social-card.jpg": 300 * KB, ICON: FILE_LIMIT}
# What makes an SVG depend on a font: a text element, or a font named in an attribute or a style (#198).
FONT_USE = re.compile(r"<text\b|font-family|@font-face")
# The pictures `readme_header.py write` draws from `product.json`: a store piece and the documentation piece, each in
# both themes (#197). Add a name here in the same commit that adds a listing or a way to the record.
HEADER = frozenset(HEADER_FOLDER + name for name in (
    "swift-package-index-light.svg", "swift-package-index-dark.svg", "documentation-light.svg", "documentation-dark.svg"))
SUFFIXES = (".png", ".jpg", ".jpeg", ".gif", ".webp", ".heic", ".tif", ".tiff", ".bmp", ".svg", ".pdf", ".icns")


def tracked(root: Path) -> list[str]:
    """Each tracked file of the checkout at ROOT that is still on disk."""
    listed = subprocess.run(["git", "-C", str(root), "ls-files", "-z"], capture_output=True, text=True, check=True)
    return [name for name in listed.stdout.split("\0") if name and (root / name).is_file()]


def check(sizes: dict[str, int]) -> list[str]:
    """One error line for each rule a picture of SIZES (path to bytes) breaks."""
    pictures = {name: size for name, size in sorted(sizes.items()) if name.lower().endswith(SUFFIXES)}
    errors = [f"{name}: not a picture the README header draws (HEADER); a capture is a workflow artifact, never a tracked file"
              for name in pictures if name.startswith(HEADER_FOLDER) and name not in HEADER]
    pictures = {name: size for name, size in pictures.items() if not name.startswith(HEADER_FOLDER) or name in HEADER}
    errors += [f"{name}: a picture outside {FOLDER}; a capture is a workflow artifact, never a tracked file"
               for name in pictures if not name.startswith(FOLDER) and name not in DESIGN]
    errors += [f"{name}: {size:,} bytes, over the {DESIGN.get(name, FILE_LIMIT):,} of one picture"
               for name, size in pictures.items() if size > DESIGN.get(name, FILE_LIMIT)]
    readme = [size for name, size in pictures.items() if name.startswith(FOLDER) and name not in HEADER]
    if len(readme) > COUNT_LIMIT:
        errors.append(f"{FOLDER}: {len(readme)} pictures, over the {COUNT_LIMIT} the README may show")
    if sum(readme) > TOTAL_LIMIT:
        errors.append(f"{FOLDER}: {sum(readme):,} bytes in all, over the {TOTAL_LIMIT:,} of the folder")
    errors += [f"{name}: a dark picture; the README shows the light one to every reader"
               for name in pictures if name.startswith(FOLDER) and name not in HEADER and name.rsplit(".", 1)[0].endswith(DARK)]
    return errors


def icon_errors(svg: str) -> list[str]:
    """One error line when the icon SVG needs a font to draw."""
    return [f"{ICON}: has {found.group(0)!r}; draw text as outlines, so the icon needs no font"
            for found in [FONT_USE.search(svg)] if found]


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    root = parser.parse_args(argv).root
    try:
        names = tracked(root)
    except (subprocess.CalledProcessError, FileNotFoundError):
        print(f"picture-check: {root} is no Git checkout", file=sys.stderr)
        return 2
    errors = check({name: (root / name).stat().st_size for name in names})
    if ICON in names:
        errors += icon_errors((root / ICON).read_text(encoding="utf-8"))
    for error in errors:
        print(f"picture-check: {error}", file=sys.stderr)
    if not errors:
        print("picture-check: ok")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
