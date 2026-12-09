#!/usr/bin/env python3
"""Fail when the public symbols of the control module differ from the committed list (#54).

`scripts/docs_check.sh` writes the symbol graphs of the module `MacDatePicker` and of its
extensions to other modules (`MacDatePicker@SwiftUI.symbols.json` and the like). This script reads
them and writes one line for each public or open symbol: its kind, its path and its declaration.
`docs/public-symbols.txt` holds the lines of the current public surface, so a removed, renamed or
changed public symbol fails the gate, and an added one must be written to the list on purpose.

  public_symbols.py check GRAPHS_DIR   # exit 1 and print each difference
  public_symbols.py write GRAPHS_DIR   # write the list from the graphs

Exit status: 0 the list matches (or was written), 1 it differs, 2 no symbol graph was found.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

LIST = Path(__file__).resolve().parent.parent / "docs" / "public-symbols.txt"
MODULE = "MacDatePicker"
PUBLIC = {"public", "open"}
SYNTHESIZED = "::SYNTHESIZED::"
HEADER = (
    "# The public symbols of the module MacDatePicker, one per line: kind, path, declaration.\n"
    "# Written by `scripts/public_symbols.py write` from the symbol graphs of `make docs`; the gate\n"
    "# fails when the code and this list differ (#54).\n"
)


def graph_files(directory: Path) -> list[Path]:
    """The graphs of the module and of its extensions to other modules."""
    return sorted(
        path
        for path in directory.glob("*.symbols.json")
        if path.name == f"{MODULE}.symbols.json" or path.name.startswith(f"{MODULE}@")
    )


def is_own(symbol: dict) -> bool:
    """A public symbol the module declares: not a member it inherits from SwiftUI or AppKit, which
    the symbol graph repeats on each type with a synthesized identifier and which the SDK owns."""
    return symbol.get("accessLevel") in PUBLIC and SYNTHESIZED not in symbol["identifier"]["precise"]


def symbol_line(symbol: dict) -> str:
    kind = symbol["kind"]["identifier"]
    path = ".".join(symbol["pathComponents"])
    declaration = "".join(fragment["spelling"] for fragment in symbol.get("declarationFragments", []))
    return "\t".join((kind, path, " ".join(declaration.split())))


def symbols(directory: Path) -> list[str]:
    """One sorted line for each public symbol of the graphs in DIRECTORY."""
    files = graph_files(directory)
    if not files:
        raise FileNotFoundError(directory)
    lines: set[str] = set()
    for path in files:
        graph = json.loads(path.read_text(encoding="utf-8"))
        lines.update(symbol_line(symbol) for symbol in graph.get("symbols", []) if is_own(symbol))
    return sorted(lines)


def committed(path: Path) -> list[str]:
    if not path.is_file():
        return []
    return [line for line in path.read_text(encoding="utf-8").splitlines() if line and not line.startswith("#")]


def differences(expected: list[str], actual: list[str]) -> list[str]:
    """`- line` for a listed symbol the code lacks, `+ line` for a public symbol the list lacks."""
    listed, built = set(expected), set(actual)
    return [f"- {line}" for line in sorted(listed - built)] + [f"+ {line}" for line in sorted(built - listed)]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("mode", choices=("check", "write"))
    parser.add_argument("graphs", type=Path)
    parser.add_argument("--list", type=Path, default=LIST)
    args = parser.parse_args(argv)
    try:
        actual = symbols(args.graphs)
    except FileNotFoundError:
        print(f"public-symbols: no symbol graph of {MODULE} in {args.graphs}", file=sys.stderr)
        return 2
    if args.mode == "write":
        args.list.write_text(HEADER + "".join(f"{line}\n" for line in actual), encoding="utf-8")
        print(f"public-symbols: wrote {len(actual)} symbols to {args.list}", file=sys.stderr)
        return 0
    found = differences(committed(args.list), actual)
    for line in found:
        print(f"public-symbols: {line}", file=sys.stderr)
    if found:
        print(
            f"public-symbols: the public surface differs from {args.list.name} in {len(found)} line(s); "
            "if the change is meant, run `make docs` and `scripts/public_symbols.py write` with the graphs folder",
            file=sys.stderr,
        )
        return 1
    print(f"public-symbols: {len(actual)} public symbols match the list", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
