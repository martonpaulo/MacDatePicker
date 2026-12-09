#!/usr/bin/env python3
"""Fail when the public symbols of the control module differ from the committed list (#54), or
when one of them has no documentation comment (#163).

`scripts/docs_check.sh` writes the symbol graphs of the module `MacDatePicker` and of its
extensions to other modules (`MacDatePicker@SwiftUI.symbols.json` and the like). This script reads
them and writes one line for each public or open symbol: its kind, its path and its declaration.
`docs/public-symbols.txt` holds the lines of the current public surface, so a removed, renamed or
changed public symbol fails the gate, and an added one must be written to the list on purpose.

A public symbol also needs a `///` comment, or its page of the documentation is empty and no DocC
warning says so. A symbol with no comment passes only when it takes its documentation from
another member: it overrides a member of AppKit or a documented member of the module, it
implements a documented requirement of a protocol its type conforms to, or the compiler wrote it
(`init(rawValue:)`), so the source holds no line to comment.

  public_symbols.py check GRAPHS_DIR   # exit 1 and print each difference and each missing comment
  public_symbols.py write GRAPHS_DIR   # write the list from the graphs
  public_symbols.py collect FROM TO    # copy the graphs the last compile of the module wrote

The compiler's graphs folder keeps the graph of an extension that the sources no longer make, as
the compiler deletes nothing there (#175). `collect` copies only the extension graphs written with
the module's own graph, so a stale one reaches neither the check nor DocC.

Exit status: 0 the list matches (or was written) and every symbol is documented, 1 the list
differs or a comment is missing, 2 no symbol graph was found.
"""

from __future__ import annotations

import argparse
import json
import shutil
import sys
from pathlib import Path

LIST = Path(__file__).resolve().parent.parent / "docs" / "public-symbols.txt"
MODULE = "MacDatePicker"
PUBLIC = {"public", "open"}
SYNTHESIZED = "::SYNTHESIZED::"
REQUIREMENT_KINDS = {"requirementOf", "optionalRequirementOf"}
# The requirements of an SDK protocol that the types of the module implement. The symbol graphs
# hold the module's own symbols alone, so they cannot say which members an SDK protocol requires.
# shortcut: a short table of names; read the SDK's own symbol graph when a second protocol or a
# requirement with overloads joins it.
SDK_REQUIREMENTS = {"s:7SwiftUI4ViewP": frozenset({"body"})}
# One compile writes the module's graph and its extension graphs together, at the end of the
# module's emission. An extension graph older than the module's by more than this is left from an
# earlier compile (#175).
# shortcut: a time window, not a record of the compile; key the graphs folder on the sources if
# two compiles ever land within the window.
SAME_COMPILE_SECONDS = 10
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


def current_graph_files(directory: Path) -> list[Path]:
    """The graphs of the module's last compile: its own graph and the extension graphs written with
    it. An empty list when the module has no graph."""
    module = directory / f"{MODULE}.symbols.json"
    if not module.is_file():
        return []
    written = module.stat().st_mtime
    return [path for path in graph_files(directory) if path.stat().st_mtime >= written - SAME_COMPILE_SECONDS]


def collect(source: Path, target: Path) -> list[Path]:
    """Copy the graphs of the module's last compile from SOURCE into TARGET; the copies they became."""
    target.mkdir(parents=True, exist_ok=True)
    return [Path(shutil.copy2(path, target / path.name)) for path in current_graph_files(source)]


def is_own(symbol: dict) -> bool:
    """A public symbol the module declares: not a member it inherits from SwiftUI or AppKit, which
    the symbol graph repeats on each type with a synthesized identifier and which the SDK owns."""
    return symbol.get("accessLevel") in PUBLIC and SYNTHESIZED not in symbol["identifier"]["precise"]


def symbol_line(symbol: dict) -> str:
    kind = symbol["kind"]["identifier"]
    path = ".".join(symbol["pathComponents"])
    declaration = "".join(fragment["spelling"] for fragment in symbol.get("declarationFragments", []))
    return "\t".join((kind, path, " ".join(declaration.split())))


def graphs(directory: Path) -> list[dict]:
    """The graphs of the module in DIRECTORY, read."""
    files = graph_files(directory)
    if not files:
        raise FileNotFoundError(directory)
    return [json.loads(path.read_text(encoding="utf-8")) for path in files]


def symbols(directory: Path) -> list[str]:
    """One sorted line for each public symbol of the graphs in DIRECTORY."""
    lines: set[str] = set()
    for graph in graphs(directory):
        lines.update(symbol_line(symbol) for symbol in graph.get("symbols", []) if is_own(symbol))
    return sorted(lines)


def is_documented(symbol: dict) -> bool:
    return any(line.get("text", "").strip() for line in symbol.get("docComment", {}).get("lines", []))


def undocumented(directory: Path) -> list[str]:
    """One sorted line, its kind, path and place, for each public symbol of the graphs in DIRECTORY
    that has no documentation comment and takes none from another member."""
    by_id: dict[str, dict] = {}
    targets: dict[tuple[str, str], list[str]] = {}
    for graph in graphs(directory):
        for symbol in graph.get("symbols", []):
            by_id[symbol["identifier"]["precise"]] = symbol
        for relation in graph.get("relationships", []):
            targets.setdefault((relation["kind"], relation["source"]), []).append(relation["target"])
    requirements: dict[str, set[str]] = {protocol: set(names) for protocol, names in SDK_REQUIREMENTS.items()}
    for (kind, source), protocols in targets.items():
        if kind in REQUIREMENT_KINDS and source in by_id and is_documented(by_id[source]):
            for protocol in protocols:
                requirements.setdefault(protocol, set()).add(by_id[source]["pathComponents"][-1])

    def takes_documentation(identifier: str, symbol: dict) -> bool:
        if "location" not in symbol:
            return True
        for overridden in targets.get(("overrides", identifier), []):
            if overridden not in by_id or is_documented(by_id[overridden]):
                return True
        name = symbol["pathComponents"][-1]
        return any(
            name in requirements.get(protocol, ())
            for owner in targets.get(("memberOf", identifier), [])
            for protocol in targets.get(("conformsTo", owner), [])
        )

    lines = {
        "\t".join((symbol["kind"]["identifier"], ".".join(symbol["pathComponents"]), place(symbol)))
        for identifier, symbol in by_id.items()
        if is_own(symbol) and not is_documented(symbol) and not takes_documentation(identifier, symbol)
    }
    return sorted(lines)


def place(symbol: dict) -> str:
    """`File.swift:line` of the declaration, with the line counted from 1 as an editor counts it."""
    location = symbol["location"]
    return f"{Path(location['uri']).name}:{location['position']['line'] + 1}"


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
    parser.add_argument("mode", choices=("check", "write", "collect"))
    parser.add_argument("graphs", type=Path)
    parser.add_argument("target", type=Path, nargs="?", help="collect: the folder to copy the graphs into")
    parser.add_argument("--list", type=Path, default=LIST)
    args = parser.parse_args(argv)
    if args.mode == "collect":
        if args.target is None:
            parser.error("collect needs the folder to copy the graphs into")
        if not collect(args.graphs, args.target):
            print(f"public-symbols: no symbol graph of {MODULE} in {args.graphs}", file=sys.stderr)
            return 2
        return 0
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
    missing = undocumented(args.graphs)
    for line in missing:
        print(f"public-symbols: no documentation comment: {line}", file=sys.stderr)
    if missing:
        print(
            f"public-symbols: {len(missing)} public symbol(s) have no documentation comment; "
            "write a `///` comment above each declaration",
            file=sys.stderr,
        )
    if found or missing:
        return 1
    print(f"public-symbols: {len(actual)} public symbols match the list, each with documentation", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
