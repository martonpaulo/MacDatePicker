#!/usr/bin/env python3
"""Tests of scripts/public_symbols.py: the public surface matches the committed list (#54), and
each public symbol has a documentation comment (#163)."""

from __future__ import annotations

import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import public_symbols  # noqa: E402


def symbol(
    kind: str, path: list[str], declaration: str, access: str = "public", precise: str = "",
    comment: str = "What it is.", line: int | None = 0,
) -> dict:
    """A symbol as the compiler writes it. An empty COMMENT leaves `docComment` out, and LINE `None`
    leaves `location` out, as for a member the compiler wrote."""
    made = {
        "identifier": {"precise": precise or identifier(path)},
        "kind": {"identifier": kind},
        "pathComponents": path,
        "accessLevel": access,
        "declarationFragments": [{"kind": "text", "spelling": part} for part in declaration.split("|")],
    }
    if comment:
        made["docComment"] = {"lines": [{"text": comment}]}
    if line is not None:
        made["location"] = {"uri": f"file:///Sources/{path[0]}.swift", "position": {"line": line, "character": 4}}
    return made


def identifier(path: list[str]) -> str:
    return "s:13MacDatePicker" + "".join(path)


def relation(kind: str, source: list[str], target: list[str] | str) -> dict:
    """A relationship between two symbols of the module, or to an SDK symbol given by its identifier."""
    return {"kind": kind, "source": identifier(source), "target": target if isinstance(target, str) else identifier(target)}


CONTROL = symbol("swift.class", ["MacDatePickerControl"], "@MainActor open |class |MacDatePickerControl", "open")
DATE_VALUE = symbol("swift.property", ["MacDatePickerControl", "dateValue"], "var |dateValue|: Date")
HIDDEN = symbol("swift.property", ["MacDatePickerControl", "field"], "var field: DateFieldView", "internal")
MODIFIER = symbol("swift.method", ["View", "macDatePickerDayMarks(_:)"], "func macDatePickerDayMarks()")
INHERITED = symbol(
    "swift.method", ["MacDatePicker", "alert(error:actions:)"], "func alert()",
    precise="s:7SwiftUI4ViewPAAE5alert::SYNTHESIZED::s:13MacDatePickerAAV",
)
OTHER_MODULE = symbol("swift.struct", ["DateFieldSegments"], "struct DateFieldSegments")


class PublicSymbolsTests(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = Path(tempfile.mkdtemp())
        self.list = self.folder / "public-symbols.txt"
        self.graph("MacDatePicker.symbols.json", [CONTROL, DATE_VALUE, HIDDEN])
        self.graph("MacDatePicker@SwiftUI.symbols.json", [MODIFIER, INHERITED])
        self.graph("MacDatePickerKit.symbols.json", [OTHER_MODULE])

    def graph(self, name: str, symbols: list[dict], relationships: list[dict] | None = None) -> None:
        content = {"symbols": symbols, "relationships": relationships or []}
        (self.folder / name).write_text(json.dumps(content), encoding="utf-8")

    def run_script(self, mode: str) -> int:
        return public_symbols.main([mode, str(self.folder), "--list", str(self.list)])

    def test_the_lines_hold_the_own_public_symbols_of_the_module_and_its_extensions_alone(self) -> None:
        lines = public_symbols.symbols(self.folder)

        self.assertEqual(
            lines,
            [
                "swift.class\tMacDatePickerControl\t@MainActor open class MacDatePickerControl",
                "swift.method\tView.macDatePickerDayMarks(_:)\tfunc macDatePickerDayMarks()",
                "swift.property\tMacDatePickerControl.dateValue\tvar dateValue: Date",
            ],
        )

    def test_a_written_list_matches(self) -> None:
        self.assertEqual(self.run_script("write"), 0)
        self.assertEqual(self.run_script("check"), 0)

    def test_a_removed_symbol_fails(self) -> None:
        self.run_script("write")
        self.graph("MacDatePicker.symbols.json", [CONTROL, HIDDEN])

        self.assertEqual(self.run_script("check"), 1)

    def test_an_added_or_changed_symbol_fails(self) -> None:
        self.run_script("write")
        changed = symbol("swift.property", ["MacDatePickerControl", "dateValue"], "var dateValue: Date?")
        self.graph("MacDatePicker.symbols.json", [CONTROL, changed, HIDDEN])

        self.assertEqual(self.run_script("check"), 1)
        self.assertEqual(
            public_symbols.differences(
                ["swift.property\tMacDatePickerControl.dateValue\tvar dateValue: Date"],
                ["swift.property\tMacDatePickerControl.dateValue\tvar dateValue: Date?"],
            ),
            [
                "- swift.property\tMacDatePickerControl.dateValue\tvar dateValue: Date",
                "+ swift.property\tMacDatePickerControl.dateValue\tvar dateValue: Date?",
            ],
        )

    def test_a_folder_with_no_graph_of_the_module_is_an_error(self) -> None:
        empty = Path(tempfile.mkdtemp())

        self.assertEqual(public_symbols.main(["check", str(empty), "--list", str(self.list)]), 2)

    # The documentation comments (#163)

    def test_a_public_symbol_with_no_comment_fails_with_its_place(self) -> None:
        self.run_script("write")
        self.assertEqual(self.run_script("check"), 0)
        bare = symbol("swift.init", ["MacDatePicker", "init(selection:)"], "init(selection:)", comment="", line=86)
        blank = symbol("swift.enum.case", ["MacDatePickerMark", "Size", "small"], "case small", comment=" ", line=11)
        internal = symbol("swift.property", ["MacDatePicker", "style"], "var style", "internal", comment="")
        self.graph("MacDatePicker.symbols.json", [CONTROL, DATE_VALUE, HIDDEN, bare, blank, internal])
        self.run_script("write")

        self.assertEqual(
            public_symbols.undocumented(self.folder),
            [
                "swift.enum.case\tMacDatePickerMark.Size.small\tMacDatePickerMark.swift:12",
                "swift.init\tMacDatePicker.init(selection:)\tMacDatePicker.swift:87",
            ],
        )
        self.assertEqual(self.run_script("check"), 1)

    def test_an_override_takes_the_comment_of_the_member_it_overrides(self) -> None:
        layout = symbol("swift.method", ["MacDatePickerControl", "layout()"], "func layout()", "open", comment="")
        base = symbol("swift.method", ["Base", "draw()"], "func draw()", "open")
        bare_base = symbol("swift.method", ["Base", "reset()"], "func reset()", "open", comment="", line=5)
        draw = symbol("swift.method", ["MacDatePickerControl", "draw()"], "func draw()", "open", comment="")
        reset = symbol("swift.method", ["MacDatePickerControl", "reset()"], "func reset()", "open", comment="", line=9)
        self.graph(
            "MacDatePicker.symbols.json",
            [CONTROL, layout, base, bare_base, draw, reset],
            [
                relation("overrides", ["MacDatePickerControl", "layout()"], "c:objc(cs)NSView(im)layout"),
                relation("overrides", ["MacDatePickerControl", "draw()"], ["Base", "draw()"]),
                relation("overrides", ["MacDatePickerControl", "reset()"], ["Base", "reset()"]),
            ],
        )

        self.assertEqual(
            public_symbols.undocumented(self.folder),
            ["swift.method\tBase.reset()\tBase.swift:6", "swift.method\tMacDatePickerControl.reset()\tMacDatePickerControl.swift:10"],
        )

    def test_a_member_takes_the_comment_of_the_requirement_it_implements(self) -> None:
        style = symbol("swift.protocol", ["MacDatePickerStyle"], "protocol MacDatePickerStyle")
        requirement = symbol("swift.method", ["MacDatePickerStyle", "makeBody(configuration:)"], "func makeBody()")
        bare = symbol("swift.method", ["MacDatePickerStyle", "reset()"], "func reset()", comment="", line=20)
        compact = symbol("swift.struct", ["MacCompactDatePickerStyle"], "struct MacCompactDatePickerStyle")
        members = [
            symbol("swift.method", ["MacCompactDatePickerStyle", name], f"func {name}", comment="", line=line)
            for line, name in enumerate(("makeBody(configuration:)", "reset()", "body", "other()"), start=30)
        ]
        self.graph(
            "MacDatePicker.symbols.json",
            [style, requirement, bare, compact, *members],
            [
                relation("requirementOf", ["MacDatePickerStyle", "makeBody(configuration:)"], ["MacDatePickerStyle"]),
                relation("requirementOf", ["MacDatePickerStyle", "reset()"], ["MacDatePickerStyle"]),
                relation("conformsTo", ["MacCompactDatePickerStyle"], ["MacDatePickerStyle"]),
                relation("conformsTo", ["MacCompactDatePickerStyle"], "s:7SwiftUI4ViewP"),
                *(relation("memberOf", ["MacCompactDatePickerStyle", member["pathComponents"][-1]], ["MacCompactDatePickerStyle"]) for member in members),
            ],
        )

        self.assertEqual(
            public_symbols.undocumented(self.folder),
            [
                "swift.method\tMacCompactDatePickerStyle.other()\tMacCompactDatePickerStyle.swift:34",
                "swift.method\tMacCompactDatePickerStyle.reset()\tMacCompactDatePickerStyle.swift:32",
                "swift.method\tMacDatePickerStyle.reset()\tMacDatePickerStyle.swift:21",
            ],
        )

    def test_a_member_the_compiler_wrote_needs_no_comment(self) -> None:
        raw = symbol("swift.init", ["MacDatePickerMark", "Size", "init(rawValue:)"], "init?(rawValue: Int)", comment="", line=None)
        self.graph("MacDatePicker.symbols.json", [CONTROL, raw])

        self.assertEqual(public_symbols.undocumented(self.folder), [])

    def test_collect_leaves_out_an_extension_graph_of_an_earlier_compile(self) -> None:
        # #175: the compiler deletes no old graph, so one of an extension the sources no longer make stays.
        self.graph("MacDatePicker.symbols.json", [CONTROL])
        self.graph("MacDatePicker@SwiftUI.symbols.json", [CONTROL])
        self.graph("MacDatePicker@Swift.symbols.json", [CONTROL])
        written = (self.folder / "MacDatePicker.symbols.json").stat().st_mtime
        os.utime(self.folder / "MacDatePicker@Swift.symbols.json", (written - 86400, written - 86400))
        target = self.folder / "module-graphs"

        self.assertEqual(public_symbols.main(["collect", str(self.folder), str(target)]), 0)

        self.assertEqual(
            sorted(path.name for path in target.iterdir()),
            ["MacDatePicker.symbols.json", "MacDatePicker@SwiftUI.symbols.json"],
        )

    def test_collect_keeps_the_graphs_of_a_build_that_compiled_nothing(self) -> None:
        # A second run on an unchanged tree writes no graph: the last compile's graphs, all old, still count.
        for name in ("MacDatePicker.symbols.json", "MacDatePicker@SwiftUI.symbols.json"):
            self.graph(name, [CONTROL])
            os.utime(self.folder / name, (1_000_000, 1_000_000))
        target = self.folder / "module-graphs"

        self.assertEqual(len(public_symbols.collect(self.folder, target)), 2)

    def test_collect_fails_with_no_module_graph(self) -> None:
        (self.folder / "MacDatePicker.symbols.json").unlink()

        self.assertEqual(public_symbols.main(["collect", str(self.folder), str(self.folder / "out")]), 2)


if __name__ == "__main__":
    unittest.main()
