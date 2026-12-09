#!/usr/bin/env python3
"""The growth of a sample app with other projects' components, beside MacDatePicker's (#151).

  comparison.py ids
  comparison.py field --id ID --key KEY
  comparison.py part --id ID [--version V] --without-binary N --with-binary N [--without-other N] [--with-other N]
  comparison.py part --id ID [--version V] --failed REASON
  comparison.py environment --macos V --xcode V --swift V
  comparison.py merge --out FILE --run URL --environment FILE [PART.json...]
  comparison.py render [--data FILE]
  comparison.py write [--data FILE] [--page FILE]
  comparison.py check [--data FILE] [--page FILE]

scripts/compare/packages.json names each package, its pinned commit and what its sample shows.
scripts/compare_size.sh builds the samples on a Mac and calls `part` for one package; the Compare
workflow calls `merge` over every part. `write` puts the table made from the merged file into the
page between two markers, and `check` fails when the page differs from the file. With neither the
file nor the page, nothing has been measured yet and `check` passes. Standard library only.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

from measurements import BYTES_PER_KILOBYTE

PACKAGES = Path(__file__).parent / "compare" / "packages.json"
DATA = Path("docs/comparisons/app-growth.json")
PAGE = Path("docs/comparisons/app-growth.md")
START = "<!-- comparison:start -->"
END = "<!-- comparison:end -->"
NOT_MEASURED = "not measured"
# Every package is a GitHub repository: its page, and the address SwiftPM clones.
GITHUB = "https://github.com/"
# The longest reason kept from a build log: one line of it.
REASON_LIMIT = 300
# The length Git shows a commit in.
SHORT_COMMIT = 7
# The tools a run measured with, as scripts/compare_size.sh reads them on the runner.
ENVIRONMENT = ("macos", "xcode", "swift")


class ComparisonError(ValueError):
    """The package list, a part or the merged file is not in the expected form."""


def packages(path: Path = PACKAGES) -> list[dict]:
    return json.loads(path.read_text(encoding="utf-8"))["packages"]


def package(identifier: str, path: Path = PACKAGES) -> dict:
    for row in packages(path):
        if row["id"] == identifier:
            return row
    raise ComparisonError(f"no package {identifier} in {path}")


def field(identifier: str, key: str, path: Path = PACKAGES) -> str:
    """One value of a package, or of the list itself when the package has no such key."""
    row = package(identifier, path)
    if key == "url":
        return f"{GITHUB}{row['repository']}.git"
    if key in row:
        return str(row[key])
    whole = json.loads(path.read_text(encoding="utf-8"))
    if key not in whole:
        raise ComparisonError(f"no {key} for {identifier} in {path}")
    return str(whole[key])


def part(row: dict, sizes: dict[str, int] | None, reason: str | None, version: str | None) -> dict:
    """The result of one package: its sizes and growth, or the reason it was not measured."""
    result = {key: row[key] for key in ("id", "name", "repository", "platform", "shows")}
    result["version"] = version or row.get("version")
    if not result["version"]:
        raise ComparisonError(f"{row['id']} has no version")
    if "revision" in row:
        result["revision"] = row["revision"]
    if sizes is None:
        cleaned = " ".join((reason or "").split())[:REASON_LIMIT]
        if not cleaned:
            raise ComparisonError(f"{row['id']} failed with no reason")
        result["not_measured"] = cleaned
        return result
    for key, value in sizes.items():
        if value < 0:
            raise ComparisonError(f"{row['id']}: {key} is {value}")
    if min(sizes["without_binary_bytes"], sizes["with_binary_bytes"]) == 0:
        raise ComparisonError(f"{row['id']}: an app of no bytes was not built")
    result.update(sizes)
    without = sizes["without_binary_bytes"] + sizes["without_other_bytes"]
    result["growth_bytes"] = sizes["with_binary_bytes"] + sizes["with_other_bytes"] - without
    result["other_growth_bytes"] = sizes["with_other_bytes"] - sizes["without_other_bytes"]
    return result


def merge(parts: list[dict], environment: dict, path: Path = PACKAGES) -> dict:
    """Every part in the order of the package list; a package with no part was not measured."""
    by_id = {row["id"]: row for row in parts}
    rows = []
    for row in packages(path):
        rows.append(by_id.get(row["id"]) or part(row, None, "its job wrote no result", row.get("version", "unknown")))
    return {"environment": environment, "packages": rows}


def _version(version: str) -> str:
    """A version tag as written, or the short form of a commit."""
    return version[:SHORT_COMMIT] if re.fullmatch("[0-9a-f]{40}", version) else version


def _count(value: int) -> str:
    return f"{value:,}"


def _kilobytes(count: int) -> str:
    return _count(round(count / BYTES_PER_KILOBYTE))


def render(data: dict) -> str:
    """The table and its notes, as the page holds them between its markers."""
    lines = [
        "| Package | Version | Platform | What the sample shows | Growth in bytes | Growth in KB |",
        "| :--- | :--- | :--- | :--- | ---: | ---: |",
    ]
    notes = []
    for row in data["packages"]:
        name = f"[{row['name']}]({GITHUB}{row['repository']})"
        if "not_measured" in row:
            growth = [NOT_MEASURED, NOT_MEASURED]
            notes.append(f"- {row['name']} was {NOT_MEASURED}: {row['not_measured']}")
        else:
            growth = [_count(row["growth_bytes"]), _kilobytes(row["growth_bytes"])]
            if row["other_growth_bytes"]:
                notes.append(
                    f"- {row['name']}: {_count(row['other_growth_bytes'])} bytes of its growth are resource "
                    "files beside the executable."
                )
        lines.append(f"| {name} | `{_version(row['version'])}` | {row['platform']} | {row['shows']} | {growth[0]} | {growth[1]} |")
    environment = data["environment"]
    lines += ["", *notes, ""] if notes else [""]
    lines.append(
        f"Measured by [this run of the Compare workflow]({environment['run']}) on macOS {environment['macos']} "
        f"with {environment['xcode']}. 1 KB is 1,000 bytes."
    )
    return "\n".join(lines) + "\n"


def section(page: str) -> str | None:
    if START not in page or END not in page:
        return None
    return page.split(START, 1)[1].split(END, 1)[0].strip("\n") + "\n"


def replaced(page: str, rendered: str) -> str:
    if section(page) is None:
        raise ComparisonError(f"the page has no {START} and {END} markers")
    before, rest = page.split(START, 1)
    return f"{before}{START}\n{rendered}{END}{rest.split(END, 1)[1]}"


def check(page: str | None, data: dict | None) -> str | None:
    """Why the page is stale, or nothing."""
    if data is None:
        return None if page is None or section(page) is None else "the page has a table and no data file"
    if page is None or section(page) is None:
        return "the data file has no page with the markers"
    if section(page) != render(data):
        return "the page differs from the data file: run scripts/comparison.py write"
    return None


def _load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=(__doc__ or "").splitlines()[0])
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("ids")
    reading = commands.add_parser("field")
    reading.add_argument("--id", required=True)
    reading.add_argument("--key", required=True)
    one = commands.add_parser("part")
    one.add_argument("--id", required=True)
    one.add_argument("--version")
    one.add_argument("--failed")
    for key in ("without-binary", "with-binary", "without-other", "with-other"):
        one.add_argument(f"--{key}", type=int, default=0)
    tools = commands.add_parser("environment")
    for key in ENVIRONMENT:
        tools.add_argument(f"--{key}", required=True)
    merging = commands.add_parser("merge")
    merging.add_argument("--out", type=Path, required=True)
    merging.add_argument("--run", required=True)
    merging.add_argument("--environment", type=Path, required=True)
    merging.add_argument("parts", type=Path, nargs="*")
    for name in ("render", "write", "check"):
        command = commands.add_parser(name)
        command.add_argument("--data", type=Path, default=DATA)
        if name != "render":
            command.add_argument("--page", type=Path, default=PAGE)
    return parser


def _dump(value: object) -> str:
    return json.dumps(value, indent=2, ensure_ascii=False) + "\n"


def main(argv: list[str]) -> int:
    args = _parser().parse_args(argv)
    try:
        if args.command == "ids":
            print(json.dumps([row["id"] for row in packages()]))
        elif args.command == "field":
            print(field(args.id, args.key))
        elif args.command == "part":
            sizes = None
            if args.failed is None:
                sizes = {
                    f"{key}_bytes": getattr(args, key)
                    for key in ("without_binary", "with_binary", "without_other", "with_other")
                }
            sys.stdout.write(_dump(part(package(args.id), sizes, args.failed, args.version)))
        elif args.command == "environment":
            sys.stdout.write(_dump({key: getattr(args, key) for key in ENVIRONMENT}))
        elif args.command == "merge":
            environment = {"run": args.run} | {key: _load(args.environment)[key] for key in ENVIRONMENT}
            args.out.write_text(_dump(merge([_load(path) for path in args.parts], environment)), encoding="utf-8")
        elif args.command == "render":
            sys.stdout.write(render(_load(args.data)))
        elif args.command == "write":
            page = args.page.read_text(encoding="utf-8")
            args.page.write_text(replaced(page, render(_load(args.data))), encoding="utf-8")
        else:
            data = _load(args.data) if args.data.exists() else None
            page = args.page.read_text(encoding="utf-8") if args.page.exists() else None
            fault = check(page, data)
            if fault:
                print(f"comparison: {fault}", file=sys.stderr)
                return 1
            print("comparison: " + ("none yet" if data is None else "the page is current"), file=sys.stderr)
    except (ComparisonError, KeyError, json.JSONDecodeError) as error:
        print(f"comparison: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
