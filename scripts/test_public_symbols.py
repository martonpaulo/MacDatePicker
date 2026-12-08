#!/usr/bin/env python3
"""Tests of scripts/public_symbols.py: the public surface matches the committed list (#54)."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import public_symbols  # noqa: E402


def symbol(kind: str, path: list[str], declaration: str, access: str = "public", precise: str = "") -> dict:
    return {
        "identifier": {"precise": precise or "s:13MacDatePicker" + "".join(path)},
        "kind": {"identifier": kind},
        "pathComponents": path,
        "accessLevel": access,
        "declarationFragments": [{"kind": "text", "spelling": part} for part in declaration.split("|")],
    }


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

    def graph(self, name: str, symbols: list[dict]) -> None:
        (self.folder / name).write_text(json.dumps({"symbols": symbols}), encoding="utf-8")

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


if __name__ == "__main__":
    unittest.main()
