#!/usr/bin/env python3
"""Fail when a tracked picture is heavy or outside the README's folder (#152).

Swift Package Manager clones the whole repository with its history, so every picture in Git weighs
on every app that adds the package, for ever. The only pictures in the tree are the README's, few
and light (owner, 2026-12-09). A capture is evidence: it stays a workflow artifact, or outside the
tree, and is never committed.

- A tracked picture is under `docs/readme/`, and nowhere else.
- No picture weighs more than 80 KB.
- `docs/readme/` holds at most 12 pictures, 600 KB in all.
- Each `<name>-light` picture there has its `<name>-dark` twin, and each dark one its light twin.
  The README names the dark file by an absolute address, which the text check cannot follow: the
  Swift Package Index rewrites only the relative `src` of an `img`, never a `srcset`.

1 KB is 1,000 bytes. A picture is a file whose name ends in one of `SUFFIXES`.

  picture_check.py [--root DIR]

Exit status: 0 every rule holds, 1 one does not (each printed), 2 DIR is no Git checkout.
"""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

FOLDER = "docs/readme/"
KB = 1000
FILE_LIMIT = 80 * KB
TOTAL_LIMIT = 600 * KB
COUNT_LIMIT = 12
TWINS = ("-light", "-dark")
SUFFIXES = (".png", ".jpg", ".jpeg", ".gif", ".webp", ".heic", ".tif", ".tiff", ".bmp", ".svg", ".pdf", ".icns")


def tracked(root: Path) -> list[str]:
    """Each tracked file of the checkout at ROOT that is still on disk."""
    listed = subprocess.run(["git", "-C", str(root), "ls-files", "-z"], capture_output=True, text=True, check=True)
    return [name for name in listed.stdout.split("\0") if name and (root / name).is_file()]


def check(sizes: dict[str, int]) -> list[str]:
    """One error line for each rule a picture of SIZES (path to bytes) breaks."""
    pictures = {name: size for name, size in sorted(sizes.items()) if name.lower().endswith(SUFFIXES)}
    errors = [f"{name}: a picture outside {FOLDER}; a capture is a workflow artifact, never a tracked file"
              for name in pictures if not name.startswith(FOLDER)]
    errors += [f"{name}: {size:,} bytes, over the {FILE_LIMIT:,} of one picture"
               for name, size in pictures.items() if size > FILE_LIMIT]
    readme = [size for name, size in pictures.items() if name.startswith(FOLDER)]
    if len(readme) > COUNT_LIMIT:
        errors.append(f"{FOLDER}: {len(readme)} pictures, over the {COUNT_LIMIT} the README may show")
    if sum(readme) > TOTAL_LIMIT:
        errors.append(f"{FOLDER}: {sum(readme):,} bytes in all, over the {TOTAL_LIMIT:,} of the folder")
    stems = {name.rsplit(".", 1)[0] for name in pictures if name.startswith(FOLDER)}
    for stem in sorted(stems):
        ends = [end for end in TWINS if stem.endswith(end)]
        if not ends:
            errors.append(f"{stem}: a README picture is named <name>-light or <name>-dark")
        elif stem.removesuffix(ends[0]) + TWINS[1 - TWINS.index(ends[0])] not in stems:
            errors.append(f"{stem}: no {TWINS[1 - TWINS.index(ends[0])].lstrip('-')} twin beside it")
    return errors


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
    for error in errors:
        print(f"picture-check: {error}", file=sys.stderr)
    if not errors:
        print("picture-check: ok")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
