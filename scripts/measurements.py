#!/usr/bin/env python3
"""The measurements of `make measure`: merge, render into the README, and check it is current (#15).

  measurements.py merge --out FILE --macos V --xcode V --swift V --commit SHA PART.json...
  measurements.py render [--data FILE]
  measurements.py write [--data FILE] [--readme FILE]
  measurements.py check [--data FILE] [--readme FILE]

scripts/measure.sh writes one JSON part per measure on a Mac; `merge` checks them and writes
docs/measurements.json, the one machine-read file. `write` puts the section generated from it into
the README between two markers, and `check` fails when that section differs from the file. With
neither the file nor the markers, nothing has been measured yet and `check` passes. Standard
library only, so it runs on Linux too.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

SCHEMA = 1
DATA = Path("docs/measurements.json")
README = Path("README.md")
START = "<!-- measurements:start -->"
END = "<!-- measurements:end -->"
# The README heading the section goes before when the README has no markers yet.
ANCHOR = "## Limitations"
NANOSECONDS_PER_MICROSECOND = 1000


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
        _require(row["native_ns"] > 0, f"{at}.native_ns is 0, so no ratio exists")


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
    if nanoseconds < NANOSECONDS_PER_MICROSECOND:
        return f"{nanoseconds:.0f} ns"
    return f"{nanoseconds / NANOSECONDS_PER_MICROSECOND:.1f} µs"


def _ratio(row: dict) -> str:
    ratio = row["ours_ns"] / row["native_ns"]
    return f"{ratio:.2f}" + (" (native is faster)" if ratio > 1 else "")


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


def render(data: dict) -> str:
    """The README section for the data, markers included. The same data always gives the same text."""
    environment = data["environment"]
    lines = [
        START,
        "## 📏 Measured against the native control",
        "",
        f"Generated by `make measure` from [`docs/measurements.json`](docs/measurements.json) on macOS "
        f"{environment['macos']}, {environment['xcode']}, at commit `{environment['commit']}`. Every "
        "extension is off unless a row names one. A ratio is the time of MacDatePicker divided by the "
        "time of the native control: below 1 is faster.",
        "",
        "### Speed",
        "",
        "| Case | Style | MacDatePicker | Native | Ratio |",
        "| :--- | :--- | ---: | ---: | ---: |",
    ]
    lines += [f"| {row['name']} | {row['style']} | {_time(row['ours_ns'])} | {_time(row['native_ns'])} | {_ratio(row)} |"
              for row in data["speed"]]
    size = data["size"]
    growth = size["ours_app_bytes"] - size["native_app_bytes"]
    lines += [
        "",
        "### Size",
        "",
        "| Sample app | Bytes |",
        "| :--- | ---: |",
        f"| With the native control | {size['native_app_bytes']:,} |",
        f"| With MacDatePicker | {size['ours_app_bytes']:,} |",
        f"| Growth | {growth:+,} |",
    ]
    if growth > 0:
        lines += ["", "The native control is part of AppKit and adds no bytes to an app, so on size the native "
                  "control is better."]
    lines += [
        "",
        "### Extensions",
        "",
        "One line per extension turned on alone. The code of every extension is in the package whether it is on or "
        "not, so an extension costs time, not bytes.",
        "",
        "| Extension | Style | Time | Ratio to native |",
        "| :--- | :--- | ---: | ---: |",
    ]
    lines += [f"| `{row['name']}` | {row['style']} | {_time(row['ours_ns'])} | {_ratio(row)} |"
              for row in data["extensions"]]
    lines += [
        "",
        "### Hit targets",
        "",
        "The controls a pointer acts on (buttons, steppers, pop-up buttons), as assistive technology reports "
        "them, and the smallest of them.",
        "",
        "| Style | MacDatePicker | Smallest | Native | Smallest |",
        "| :--- | ---: | ---: | ---: | ---: |",
    ]
    for row in data["hit_targets"]:
        ours, native = row["ours"], row["native"]
        note = " (native is larger)" if _smaller(ours, native) else ""
        lines.append(f"| {row['style']} | {ours['count']} | {_size(ours)}{note} | {native['count']} | {_size(native)} |")
    lines += [
        "",
        "### Accessibility elements",
        "",
        "| Style | MacDatePicker | Native |",
        "| :--- | ---: | ---: |",
    ]
    lines += [f"| {row['style']} | {row['ours']} | {row['native']} |" for row in data["accessibility"]]
    lines.append(END)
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
        if name != "render":
            command.add_argument("--readme", type=Path, default=README)
    args = parser.parse_args(argv)

    try:
        if args.command == "merge":
            environment = {key: getattr(args, key) for key in ("macos", "xcode", "swift", "commit")}
            data = merge([_load(part) for part in args.parts], environment)
            args.out.write_text(json.dumps(data, indent=2, sort_keys=True, ensure_ascii=False) + "\n", encoding="utf-8")
        elif args.command == "render":
            sys.stdout.write(render(validate(_load(args.data))))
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
