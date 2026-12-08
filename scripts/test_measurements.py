#!/usr/bin/env python3
"""Tests of scripts/measurements.py: the format, the README section and its staleness check (#15)."""

from __future__ import annotations

import copy
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import measurements  # noqa: E402

ENVIRONMENT = {"macos": "27.2", "xcode": "Xcode 27.2", "swift": "Swift version 6.4.2", "commit": "abc1234"}
PARTS = [
    {"speed": [{"name": "a new date, redrawn", "style": "graphical", "ours_ns": 12_000.0, "native_ns": 10_000.0}]},
    {"extensions": [{"name": "minuteInterval", "style": "graphical", "ours_ns": 800.0, "native_ns": 1_000.0}]},
    {"size": {"native_app_bytes": 60_000, "ours_app_bytes": 460_000}},
    {"hit_targets": [{"style": "graphical",
                      "ours": {"count": 44, "min_width": 24.0, "min_height": 24.0},
                      "native": {"count": 3, "min_width": 13.0, "min_height": 13.0}}]},
    {"accessibility": [{"style": "graphical", "ours": 51, "native": 7}]},
]
README = "# MacDatePicker\n\nIntro.\n\n## Limitations\n\n- None.\n"


def sample() -> dict:
    return measurements.merge(copy.deepcopy(PARTS), dict(ENVIRONMENT))


class FormatTests(unittest.TestCase):
    def test_merged_parts_follow_the_format(self) -> None:
        data = sample()
        self.assertEqual(data["schema"], measurements.SCHEMA)
        self.assertEqual(data["size"]["ours_app_bytes"], 460_000)

    def test_two_parts_with_one_key_are_refused(self) -> None:
        with self.assertRaisesRegex(measurements.MeasurementError, "two parts give speed"):
            measurements.merge(copy.deepcopy(PARTS) + [PARTS[0]], dict(ENVIRONMENT))

    def test_a_missing_measure_is_refused(self) -> None:
        with self.assertRaisesRegex(measurements.MeasurementError, "accessibility"):
            measurements.merge(copy.deepcopy(PARTS[:-1]), dict(ENVIRONMENT))

    def test_a_negative_time_and_a_zero_native_time_are_refused(self) -> None:
        parts = copy.deepcopy(PARTS)
        parts[0]["speed"][0]["ours_ns"] = -1
        with self.assertRaisesRegex(measurements.MeasurementError, "ours_ns"):
            measurements.merge(parts, dict(ENVIRONMENT))
        parts = copy.deepcopy(PARTS)
        parts[0]["speed"][0]["native_ns"] = 0
        with self.assertRaisesRegex(measurements.MeasurementError, "no ratio"):
            measurements.merge(parts, dict(ENVIRONMENT))

    def test_no_target_needs_no_smallest_size(self) -> None:
        parts = copy.deepcopy(PARTS)
        parts[3]["hit_targets"][0]["native"] = {"count": 0}
        data = measurements.merge(parts, dict(ENVIRONMENT))
        self.assertIn("| graphical | 44 | 24 × 24 pt | 0 | none |", measurements.render(data))


class RenderTests(unittest.TestCase):
    def test_targets_that_report_no_size_count_and_have_no_smallest_size(self) -> None:
        parts = copy.deepcopy(PARTS)
        parts[3]["hit_targets"][0]["native"] = {"count": 3}
        data = measurements.merge(parts, dict(ENVIRONMENT))
        self.assertIn("| graphical | 44 | 24 × 24 pt | 3 | not reported |", measurements.render(data))

    def test_one_smallest_side_alone_and_a_size_without_a_control_are_refused(self) -> None:
        for native, fault in (({"count": 3, "min_width": 13.0}, "or neither"),
                              ({"count": 0, "min_width": 13.0, "min_height": 13.0}, "no control")):
            parts = copy.deepcopy(PARTS)
            parts[3]["hit_targets"][0]["native"] = native
            with self.assertRaisesRegex(measurements.MeasurementError, fault):
                measurements.merge(parts, dict(ENVIRONMENT))

    def test_the_section_has_its_markers_and_every_measure(self) -> None:
        text = measurements.render(sample())
        self.assertTrue(text.startswith(measurements.START))
        self.assertTrue(text.endswith(measurements.END + "\n"))
        self.assertIn("| a new date, redrawn | graphical | 12.0 µs | 10.0 µs | 1.20 (native is faster) |", text)
        self.assertIn("| `minuteInterval` | graphical | 800 ns | 0.80 |", text)
        self.assertIn("| Growth | +400,000 |", text)
        self.assertIn("| graphical | 51 | 7 |", text)
        self.assertIn("commit `abc1234`", text)

    def test_where_the_native_control_is_better_the_section_says_so(self) -> None:
        text = measurements.render(sample())
        self.assertIn("on size the native control is better", text)
        self.assertIn("native is faster", text)
        smaller = sample()
        smaller["hit_targets"][0]["ours"].update(min_width=10.0, min_height=10.0)
        self.assertIn("10 × 10 pt (native is larger)", measurements.render(smaller))

    def test_a_smaller_app_has_no_size_note(self) -> None:
        data = sample()
        data["size"]["ours_app_bytes"] = 60_000
        self.assertNotIn("native control is better", measurements.render(data))

    def test_the_same_data_gives_the_same_text(self) -> None:
        self.assertEqual(measurements.render(sample()), measurements.render(sample()))


class ReadmeTests(unittest.TestCase):
    def test_the_first_write_goes_before_the_limitations(self) -> None:
        readme = measurements.replaced(README, measurements.render(sample()))
        self.assertLess(readme.index(measurements.START), readme.index("## Limitations"))
        self.assertIsNone(measurements.check(readme, sample()))

    def test_a_second_write_replaces_the_section(self) -> None:
        first = measurements.replaced(README, measurements.render(sample()))
        changed = sample()
        changed["accessibility"][0]["ours"] = 52
        second = measurements.replaced(first, measurements.render(changed))
        self.assertEqual(second.count(measurements.START), 1)
        self.assertIn("| graphical | 52 | 7 |", second)

    def test_a_stale_section_fails_the_check(self) -> None:
        readme = measurements.replaced(README, measurements.render(sample()))
        changed = sample()
        changed["environment"]["commit"] = "def5678"
        self.assertIn("stale", measurements.check(readme, changed) or "")

    def test_nothing_measured_and_no_section_passes(self) -> None:
        self.assertIsNone(measurements.check(README, None))

    def test_data_without_a_section_and_a_section_without_data_fail(self) -> None:
        self.assertIn("no measurement section", measurements.check(README, sample()) or "")
        readme = measurements.replaced(README, measurements.render(sample()))
        self.assertIn("missing", measurements.check(readme, None) or "")

    def test_a_lone_or_reversed_marker_is_refused(self) -> None:
        with self.assertRaises(measurements.MeasurementError):
            measurements.section(README + measurements.END + "\n" + measurements.START)


class CommandLineTests(unittest.TestCase):
    def test_merge_write_and_check_round_trip(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            paths = []
            for index, part in enumerate(PARTS):
                path = root / f"part{index}.json"
                path.write_text(json.dumps(part), encoding="utf-8")
                paths.append(str(path))
            data, readme = root / "measurements.json", root / "README.md"
            readme.write_text(README, encoding="utf-8")
            environment = [f"--{key}={value}" for key, value in ENVIRONMENT.items()]
            self.assertEqual(measurements.main(["merge", "--out", str(data), *environment, *paths]), 0)
            self.assertEqual(measurements.main(["check", "--data", str(data), "--readme", str(readme)]), 1)
            self.assertEqual(measurements.main(["write", "--data", str(data), "--readme", str(readme)]), 0)
            self.assertEqual(measurements.main(["check", "--data", str(data), "--readme", str(readme)]), 0)

    def test_a_file_that_is_not_json_fails(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            data = Path(folder) / "measurements.json"
            data.write_text("{", encoding="utf-8")
            self.assertEqual(measurements.main(["render", "--data", str(data)]), 1)


if __name__ == "__main__":
    unittest.main()
