#!/usr/bin/env python3
"""The measurements of `make measure`: merge, render into the README, and check it is current (#15).

  measurements.py merge --out FILE --macos V --xcode V --swift V --commit SHA PART.json...
  measurements.py render [--data FILE] [--plain]
  measurements.py write [--data FILE] [--readme FILE]
  measurements.py check [--data FILE] [--readme FILE]

scripts/measure.sh writes one JSON part per measure on a Mac; `merge` checks them and writes
docs/measurements.json, the one machine-read file. `write` puts the section generated from it into
the README between two markers, and `check` fails when that section differs from the file.
`render --plain` prints the section with uncoloured marks, for a reader that is not GitHub. With
neither the file nor the markers, nothing has been measured yet and `check` passes. Standard
library only, so it runs on Linux too.
"""

from __future__ import annotations

import argparse
import json
import sys
from collections.abc import Callable
from pathlib import Path

SCHEMA = 2
DATA = Path("docs/measurements.json")
README = Path("README.md")
START = "<!-- measurements:start -->"
END = "<!-- measurements:end -->"
# The README heading the section goes before when the README has no markers yet.
ANCHOR = "## Limitations"
# The units a reader sees (CONTRIBUTING.md, "Comparisons with the native control"); the file keeps
# nanoseconds and bytes.
NANOSECONDS_PER_MILLISECOND = 1_000_000
# Decimal units, as Finder shows a size.
BYTES_PER_KILOBYTE = 1000
BYTES_PER_MEGABYTE = 1_000_000
# The marks of a Result cell: a triangle up when MacDatePicker is better, down when the native
# control is, two of them from a factor of STRONG up, and a dash for about the same. The words after
# a mark say the same, so the mark is never alone.
UP, SAME, DOWN = "▲", "–", "▼"
STRONG = 2.0
# GitHub draws mathematics in Markdown, the one way to colour a word there. Any other reader shows
# the expression as written, so only the README takes the coloured marks.
GREEN, RED = "green", "red"
# A space a line never breaks at, as Markdown writes it: a narrow page wraps the names of a table,
# never a number from its unit or a mark from its words.
JOINED = "&nbsp;"


class MeasurementError(ValueError):
    """A part or a file that does not follow the format."""


# MARK: - Format


def _require(condition: bool, message: str) -> None:
    if not condition:
        raise MeasurementError(message)


def _number(value: object, where: str, optional: bool = False) -> None:
    if optional and value is None:
        return
    _require(isinstance(value, (int, float)) and not isinstance(value, bool) and value >= 0,
             f"{where} is not a number of 0 or more: {value!r}")


def _speed_rows(rows: object, where: str) -> None:
    _require(isinstance(rows, list) and rows, f"{where} is not a list of cases")
    for index, row in enumerate(rows):
        at = f"{where}[{index}]"
        _require(isinstance(row, dict), f"{at} is not an object")
        _require(isinstance(row.get("name"), str) and isinstance(row.get("style"), str), f"{at} needs a name and a style")
        _number(row.get("ours_ns"), f"{at}.ours_ns")
        _number(row.get("native_ns"), f"{at}.native_ns")
        _require(row["native_ns"] > 0 and row["ours_ns"] > 0, f"{at} has a time of 0, so no factor exists")
        _number(row.get("spread"), f"{at}.spread")


def _targets(targets: object, where: str) -> None:
    _require(isinstance(targets, dict), f"{where} is not an object")
    _require(isinstance(targets.get("count"), int) and targets["count"] >= 0, f"{where}.count is not a count")
    # A control can report an empty frame, as the arrows of the native calendar do: it counts and
    # has no size, so the smallest size is absent when no control reports one.
    for key in ("min_width", "min_height"):
        _number(targets.get(key), f"{where}.{key}", optional=True)
    _require((targets.get("min_width") is None) == (targets.get("min_height") is None),
             f"{where} needs both a smallest width and a smallest height, or neither")
    _require(targets["count"] > 0 or targets.get("min_width") is None, f"{where} has a size and no control")


def validate(data: dict) -> dict:
    """The data when it follows the format, or a MeasurementError naming the first fault."""
    _require(data.get("schema") == SCHEMA, f"schema is {data.get('schema')!r}, not {SCHEMA}")
    environment = data.get("environment")
    _require(isinstance(environment, dict), "environment is missing")
    for key in ("macos", "xcode", "swift", "commit"):
        _require(isinstance(environment.get(key), str) and environment[key], f"environment.{key} is missing")
    _speed_rows(data.get("speed"), "speed")
    _speed_rows(data.get("extensions"), "extensions")
    size = data.get("size")
    _require(isinstance(size, dict), "size is missing")
    _number(size.get("native_app_bytes"), "size.native_app_bytes")
    _number(size.get("ours_app_bytes"), "size.ours_app_bytes")
    hit_targets = data.get("hit_targets")
    _require(isinstance(hit_targets, list) and hit_targets, "hit_targets is not a list")
    for index, row in enumerate(hit_targets):
        _require(isinstance(row, dict) and isinstance(row.get("style"), str), f"hit_targets[{index}] needs a style")
        _targets(row.get("ours"), f"hit_targets[{index}].ours")
        _targets(row.get("native"), f"hit_targets[{index}].native")
    elements = data.get("accessibility")
    _require(isinstance(elements, list) and elements, "accessibility is not a list")
    for index, row in enumerate(elements):
        _require(isinstance(row, dict) and isinstance(row.get("style"), str), f"accessibility[{index}] needs a style")
        _require(isinstance(row.get("ours"), int) and isinstance(row.get("native"), int),
                 f"accessibility[{index}] needs two counts")
    return data


def merge(parts: list[dict], environment: dict) -> dict:
    """One file from the parts of each measure: every key once, then checked."""
    data: dict = {"schema": SCHEMA, "environment": environment}
    for part in parts:
        for key, value in part.items():
            _require(key not in data, f"two parts give {key}")
            data[key] = value
    return validate(data)


# MARK: - Rendering


def _time(nanoseconds: float) -> str:
    """A time in milliseconds with three decimals: one unit for every row, so a column compares at
    a glance."""
    # shortcut: a time under 500 ns reads `0.000 ms`, add a decimal when a measured case gets that fast
    return f"{nanoseconds / NANOSECONDS_PER_MILLISECOND:.3f}{JOINED}ms"


def _bytes(count: int) -> str:
    """A size as Finder shows it, in decimal units: whole kilobytes, then megabytes with one decimal
    from 1,000,000 bytes up. A size under one kilobyte stays in bytes, so it never reads `0 KB`."""
    if count < BYTES_PER_KILOBYTE:
        return f"{count:,}{JOINED}bytes"
    kilobytes = (count + BYTES_PER_KILOBYTE // 2) // BYTES_PER_KILOBYTE
    # A size that rounds up to 1,000 KB reads in megabytes, never `1000 KB`.
    if kilobytes >= BYTES_PER_KILOBYTE:
        return f"{count / BYTES_PER_MEGABYTE:.1f}{JOINED}MB"
    return f"{kilobytes}{JOINED}KB"


def _mark(better: bool, factor: float, coloured: bool) -> str:
    """The mark for a result that is not «about the same»: its direction, and its strength from the
    measured factor. Coloured, it is an expression GitHub draws in green or red."""
    triangles = (UP if better else DOWN) * (2 if factor >= STRONG else 1)
    if not coloured:
        return triangles
    return f"$\\color{{{GREEN if better else RED}}}{{\\textsf{{{triangles}}}}}$"


def _factor(factor: float) -> str:
    """A factor of 1 or more as a reader takes it in at a glance: 1.15, 2.8, 12."""
    if factor < 2:
        return f"{factor:.2f}"
    return f"{factor:.1f}" if factor < 10 else f"{factor:.0f}"


def _speed_result(row: dict, coloured: bool = False) -> str:
    """Who is faster and by what factor: the slower time over the faster one. Two times closer than
    the row's own spread are about the same."""
    ours, native = row["ours_ns"], row["native_ns"]
    factor = max(ours, native) / min(ours, native)
    if factor - 1 <= row["spread"]:
        return f"{SAME}{JOINED}about{JOINED}the{JOINED}same"
    words = f"{_factor(factor)}×{JOINED}{'faster' if ours < native else 'slower'}"
    return f"{_mark(ours < native, factor, coloured)}{JOINED}{words}"


def _size_result(size: dict, coloured: bool = False) -> str:
    """Who is smaller and by how much. The difference comes from the bytes, never from the rounded
    cells, and the strength of the mark from the ratio of the two sizes."""
    ours, native = size["ours_app_bytes"], size["native_app_bytes"]
    if ours == native:
        return f"{SAME}{JOINED}the same size"
    smaller, larger = min(ours, native), max(ours, native)
    # A size of 0 has no ratio: the other one is larger by any factor.
    mark = _mark(ours < native, larger / smaller if smaller else STRONG, coloured)
    return f"{mark}{JOINED}{'MacDatePicker' if ours < native else 'native'} is smaller by {_bytes(larger - smaller)}"


def _extension(name: str) -> str:
    """An extension's name as code. A name of two parts, `selectionKind: duration`, takes a line for
    each: on one line it makes the table wider than GitHub's README column, and the page then breaks
    a mark from its words."""
    return "<br />".join(f"`{part}`" for part in name.replace(": ", ":\n").split("\n"))


def _speed_table(first: str, rows: list[dict], name: Callable[[str], str], coloured: bool) -> list[str]:
    lines = [f"| {first} | Style | Native | MacDatePicker | Result |", "| :--- | :--- | ---: | ---: | :--- |"]
    return lines + [
        f"| {name(row['name'])} | {row['style']} | {_time(row['native_ns'])} | {_time(row['ours_ns'])} "
        f"| {_speed_result(row, coloured)} |" for row in rows]


def _extension_tables(rows: list[dict], coloured: bool) -> list[str]:
    """One table for each style, in the order the styles first appear, under a line that names the
    style. One table with a Style column is wider than GitHub's README column, so the page would
    scroll sideways (the `width` rule of scripts/text_check.py)."""
    lines: list[str] = []
    for style in dict.fromkeys(row["style"] for row in rows):
        lines += [
            f"In the {style} style:",
            "",
            "| Extension | Native | MacDatePicker | Result |",
            "| :--- | ---: | ---: | :--- |",
            *(f"| {_extension(row['name'])} | {_time(row['native_ns'])} | {_time(row['ours_ns'])} "
              f"| {_speed_result(row, coloured)} |" for row in rows if row["style"] == style),
            "",
        ]
    return lines


def _size(targets: dict) -> str:
    if targets["count"] == 0:
        return "none"
    if targets.get("min_width") is None:
        return "not reported"
    return f"{targets['min_width']:g} × {targets['min_height']:g} pt"


def _smaller(ours: dict, native: dict) -> bool:
    """Whether the native control's smallest target is larger on both sides than ours."""
    if ours.get("min_width") is None or native.get("min_width") is None:
        return False
    return native["min_width"] > ours["min_width"] and native["min_height"] > ours["min_height"]


def render(data: dict, coloured: bool = True) -> str:
    """The README section for the data, markers included. The same data always gives the same text.
    The marks are coloured for GitHub, which the README is read on; `coloured=False` gives the plain
    triangles for any other reader, such as a DocC article.

    Every table reads the native control first, then MacDatePicker, then the result in words
    (CONTRIBUTING.md, "Comparisons with the native control")."""
    environment = data["environment"]
    spread = max(row["spread"] for row in data["speed"] + data["extensions"])
    lines = [
        START,
        "## 📏 Measured against the native control",
        "",
        f"Measured on macOS {environment['macos']} with {environment['xcode']}, at commit "
        f"`{environment['commit']}`. `make measure` writes the numbers to "
        "[`docs/measurements.json`](docs/measurements.json), and this section is generated from that file. "
        "Every extension is off unless a row names one.",
        "",
        "### Speed",
        "",
        *_speed_table("Case", data["speed"], str, coloured),
        "",
        f"{_mark(True, 1, coloured)} MacDatePicker is better, {SAME} about the same, {_mark(False, 1, coloured)} the "
        f"native control is better; two triangles mean a factor of {STRONG:g} or more, and the words after a mark "
        "say the same. Times are in milliseconds (ms). A factor is the slower time divided "
        "by the faster one, taken before rounding. Each time is measured in five blocks of rounds, and two times are «about the same» when they differ by less than "
        f"the blocks of that row differ among themselves: at most {spread:.0%} in this run.",
    ]
    size = data["size"]
    lines += [
        "",
        "### Size",
        "",
        "| Measure | Native | MacDatePicker | Result |",
        "| :--- | ---: | ---: | :--- |",
        f"| Sample app | {_bytes(size['native_app_bytes'])} | {_bytes(size['ours_app_bytes'])} "
        f"| {_size_result(size, coloured)} |",
        "",
        "Sizes are as Finder shows them: 1 KB is 1,000 bytes and 1 MB is 1,000 KB. The native control is part "
        "of AppKit and adds no bytes to an app.",
        "",
        "### Extensions",
        "",
        "One line per extension turned on alone, against the native control without it. The code of every "
        "extension is in the package whether it is on or not, so an extension costs time, not bytes.",
        "",
        *_extension_tables(data["extensions"], coloured),
        "### Hit targets",
        "",
        "The controls a pointer acts on (buttons, steppers, pop-up buttons), as assistive technology reports "
        "them, and the smallest of them.",
        "",
        "| Style | Native | Smallest | MacDatePicker | Smallest |",
        "| :--- | ---: | ---: | ---: | ---: |",
    ]
    for row in data["hit_targets"]:
        ours, native = row["ours"], row["native"]
        note = " (native is larger)" if _smaller(ours, native) else ""
        lines.append(f"| {row['style']} | {native['count']} | {_size(native)} | {ours['count']} | {_size(ours)}{note} |")
    lines += [
        "",
        "The counts are no score. The native control reports its whole calendar as a few controls, and "
        "MacDatePicker reports each day as one, so a higher count means that a pointer and assistive technology "
        "reach more parts by name.",
        "",
        "### Accessibility elements",
        "",
        "| Style | Native | MacDatePicker |",
        "| :--- | ---: | ---: |",
    ]
    lines += [f"| {row['style']} | {row['native']} | {row['ours']} |" for row in data["accessibility"]]
    lines += [
        "",
        "These counts are no score either. The native control is one element for its whole calendar; "
        "MacDatePicker gives each day, each segment of the field and the clock its own element, "
        "which is finer reach for assistive technology, not more of the same thing.",
        END,
    ]
    return "\n".join(lines) + "\n"


# MARK: - README


def section(readme: str) -> str | None:
    """The generated section of a README, markers included, or None when it has none."""
    start, end = readme.find(START), readme.find(END)
    if start < 0 and end < 0:
        return None
    _require(0 <= start < end, "the README's measurement markers are not one start then one end")
    return readme[start:end + len(END)] + "\n"


def replaced(readme: str, rendered: str) -> str:
    """The README with its section replaced, or placed before its Limitations heading."""
    current = section(readme)
    if current is not None:
        return readme.replace(current, rendered, 1)
    _require(ANCHOR in readme, f"the README has neither the markers nor the heading {ANCHOR!r}")
    return readme.replace(ANCHOR, rendered + "\n<br />\n\n" + ANCHOR, 1)


def check(readme: str, data: dict | None) -> str | None:
    """The fault of the README against the data, or None when they agree."""
    current = section(readme)
    if data is None:
        return None if current is None else "the README has a measurement section but docs/measurements.json is missing"
    if current is None:
        return "the README has no measurement section; run `make measure-readme`"
    if current != render(data):
        return "the README's measurement section is stale; run `make measure-readme`"
    return None


# MARK: - Command line


def _load(path: Path) -> dict:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as error:
        raise MeasurementError(f"{path} is not JSON: {error}") from error
    _require(isinstance(value, dict), f"{path} is not a JSON object")
    return value


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest="command", required=True)
    merging = commands.add_parser("merge")
    merging.add_argument("--out", type=Path, required=True)
    for key in ("macos", "xcode", "swift", "commit"):
        merging.add_argument(f"--{key}", required=True)
    merging.add_argument("parts", type=Path, nargs="+")
    for name in ("render", "write", "check"):
        command = commands.add_parser(name)
        command.add_argument("--data", type=Path, default=DATA)
        if name == "render":
            command.add_argument("--plain", action="store_true")
        else:
            command.add_argument("--readme", type=Path, default=README)
    args = parser.parse_args(argv)

    try:
        if args.command == "merge":
            environment = {key: getattr(args, key) for key in ("macos", "xcode", "swift", "commit")}
            data = merge([_load(part) for part in args.parts], environment)
            args.out.write_text(json.dumps(data, indent=2, sort_keys=True, ensure_ascii=False) + "\n", encoding="utf-8")
        elif args.command == "render":
            sys.stdout.write(render(validate(_load(args.data)), coloured=not args.plain))
        elif args.command == "write":
            readme = args.readme.read_text(encoding="utf-8")
            args.readme.write_text(replaced(readme, render(validate(_load(args.data)))), encoding="utf-8")
        else:
            data = validate(_load(args.data)) if args.data.exists() else None
            fault = check(args.readme.read_text(encoding="utf-8"), data)
            if fault:
                print(f"measurements: {fault}", file=sys.stderr)
                return 1
            print("measurements: " + ("none yet" if data is None else "the README is current"), file=sys.stderr)
    except MeasurementError as error:
        print(f"measurements: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
