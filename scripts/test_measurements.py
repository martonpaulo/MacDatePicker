#!/usr/bin/env python3
"""Tests of scripts/measurements.py: the format, the README section and its staleness check (#15)."""

from __future__ import annotations

import contextlib
import copy
import io
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import measurements  # noqa: E402

ENVIRONMENT = {"macos": "27.2", "xcode": "Xcode 27.2", "swift": "Swift version 6.4.2", "commit": "abc1234"}
PARTS = [
    {"speed": [{"name": "a new date, redrawn", "style": "graphical", "ours_ns": 12_000.0, "native_ns": 10_000.0,
                "spread": 0.05}]},
    {"extensions": [{"name": "minuteInterval", "style": "graphical", "ours_ns": 800.0, "native_ns": 1_000.0,
                     "spread": 0.1}]},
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
        with self.assertRaisesRegex(measurements.MeasurementError, "no factor"):
            measurements.merge(parts, dict(ENVIRONMENT))

    def test_no_target_needs_no_smallest_size(self) -> None:
        parts = copy.deepcopy(PARTS)
        parts[3]["hit_targets"][0]["native"] = {"count": 0}
        data = measurements.merge(parts, dict(ENVIRONMENT))
        self.assertIn("| graphical | 0 | none | 44 | 24 × 24 pt |", measurements.render(data))


class RenderTests(unittest.TestCase):
    def test_targets_that_report_no_size_count_and_have_no_smallest_size(self) -> None:
        parts = copy.deepcopy(PARTS)
        parts[3]["hit_targets"][0]["native"] = {"count": 3}
        data = measurements.merge(parts, dict(ENVIRONMENT))
        self.assertIn("| graphical | 3 | not reported | 44 | 24 × 24 pt |", measurements.render(data))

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
        self.assertIn("| a new date, redrawn | graphical | 0.010&nbsp;ms | 0.012&nbsp;ms | $\\color{red}{\\textsf{▼}}$&nbsp;1.20×&nbsp;slower |",
                      text)
        self.assertIn("| `minuteInterval` | 0.001&nbsp;ms | 0.001&nbsp;ms | $\\color{green}{\\textsf{▲}}$&nbsp;1.25×&nbsp;faster |",
                      text)
        self.assertIn("| Sample app | 60&nbsp;KB | 460&nbsp;KB | $\\color{red}{\\textsf{▼▼}}$&nbsp;native is smaller by 400&nbsp;KB |", text)
        self.assertIn("| graphical | 3 | 13 × 13 pt | 44 | 24 × 24 pt |", text)
        self.assertIn("| graphical | 7 | 51 |", text)
        self.assertIn("commit `abc1234`", text)

    def test_every_table_reads_the_native_control_first(self) -> None:
        headers = [line for line in measurements.render(sample()).splitlines() if "MacDatePicker |" in line]
        self.assertEqual(len(headers), 5)
        for header in headers:
            self.assertLess(header.index("Native"), header.index("MacDatePicker"), header)

    def test_a_result_has_its_mark_and_its_words(self) -> None:
        def result(ours: float, native: float, spread: float = 0.05) -> str:
            return measurements._speed_result({"ours_ns": ours, "native_ns": native, "spread": spread})

        self.assertEqual(result(1_000, 2_800), "▲▲&nbsp;2.8×&nbsp;faster")
        self.assertEqual(result(1_130, 1_000), "▼&nbsp;1.13×&nbsp;slower")
        self.assertEqual(result(1_000, 12_400), "▲▲&nbsp;12×&nbsp;faster")
        self.assertEqual(result(1_020, 1_000), "–&nbsp;about&nbsp;the&nbsp;same")
        self.assertEqual(result(1_000, 1_020), "–&nbsp;about&nbsp;the&nbsp;same")

    def test_the_noise_band_ends_at_the_spread_of_the_row(self) -> None:
        def result(ours: float, spread: float) -> str:
            return measurements._speed_result({"ours_ns": ours, "native_ns": 1_000, "spread": spread})

        self.assertEqual(result(1_250, 0.25), "–&nbsp;about&nbsp;the&nbsp;same")
        self.assertEqual(result(1_251, 0.25), "▼&nbsp;1.25×&nbsp;slower")
        self.assertEqual(result(800, 0.25), "–&nbsp;about&nbsp;the&nbsp;same")
        self.assertEqual(result(799, 0.25), "▲&nbsp;1.25×&nbsp;faster")
        self.assertEqual(result(1_001, 0), "▼&nbsp;1.00×&nbsp;slower")
        self.assertIn("at most 10% in this run", measurements.render(sample()))

    def test_the_size_result_says_who_is_smaller(self) -> None:
        self.assertEqual(measurements._size_result({"native_app_bytes": 5, "ours_app_bytes": 5}), "–&nbsp;the same size")
        self.assertEqual(measurements._size_result({"native_app_bytes": 9_000, "ours_app_bytes": 5_000}),
                         "▲&nbsp;MacDatePicker is smaller by 4&nbsp;KB")
        self.assertEqual(measurements._size_result({"native_app_bytes": 51_208, "ours_app_bytes": 782_568}),
                         "▼▼&nbsp;native is smaller by 731&nbsp;KB")
        self.assertEqual(measurements._size_result({"native_app_bytes": 51_208, "ours_app_bytes": 2_551_208}),
                         "▼▼&nbsp;native is smaller by 2.5&nbsp;MB")

    def test_a_time_is_in_milliseconds_with_three_decimals(self) -> None:
        for nanoseconds, text in ((1_108_000.0, "1.108&nbsp;ms"), (503_200.0, "0.503&nbsp;ms"), (1_504_700.0, "1.505&nbsp;ms"),
                                  (351_900.0, "0.352&nbsp;ms"), (800.0, "0.001&nbsp;ms"), (12_345_678.0, "12.346&nbsp;ms")):
            self.assertEqual(measurements._time(nanoseconds), text)

    def test_every_time_of_a_section_has_the_one_unit(self) -> None:
        data = sample()
        data["speed"][0].update(native_ns=400.0, ours_ns=2_500_000_000.0)
        text = measurements.render(data)
        self.assertIn("| a new date, redrawn | graphical | 0.000&nbsp;ms | 2500.000&nbsp;ms |", text)
        for unit in (" ns |", " µs |", " s |"):
            self.assertNotIn(unit, text)
        self.assertEqual(text.count("Times are in milliseconds (ms)."), 1)

    def test_a_size_is_in_decimal_kilobytes_then_megabytes(self) -> None:
        for count, text in ((0, "0&nbsp;bytes"), (999, "999&nbsp;bytes"), (1_000, "1&nbsp;KB"), (1_499, "1&nbsp;KB"), (1_500, "2&nbsp;KB"),
                            (51_208, "51&nbsp;KB"), (782_568, "783&nbsp;KB"), (999_499, "999&nbsp;KB"), (999_500, "1.0&nbsp;MB"),
                            (1_000_000, "1.0&nbsp;MB"), (1_260_000, "1.3&nbsp;MB"), (2_551_208, "2.6&nbsp;MB")):
            self.assertEqual(measurements._bytes(count), text)

    def test_the_size_row_has_no_raw_bytes_and_says_its_unit_once(self) -> None:
        data = sample()
        data["size"] = {"native_app_bytes": 51_208, "ours_app_bytes": 782_568}
        text = measurements.render(data, coloured=False)
        self.assertIn("| Sample app | 51&nbsp;KB | 783&nbsp;KB | ▼▼&nbsp;native is smaller by 731&nbsp;KB |", text)
        self.assertEqual(text.count("1 KB is 1,000 bytes"), 1)
        for raw in ("51,208", "782,568", "731,360", "in bytes"):
            self.assertNotIn(raw, text)

    def test_a_factor_comes_from_the_measured_times_not_the_rounded_ones(self) -> None:
        # Both times read 0.001 ms, and the factor still says which is faster and by how much.
        row = {"ours_ns": 600.0, "native_ns": 1_400.0, "spread": 0.05}
        self.assertEqual(measurements._time(row["ours_ns"]), measurements._time(row["native_ns"]))
        self.assertEqual(measurements._speed_result(row), "▲▲&nbsp;2.3×&nbsp;faster")

    def test_two_triangles_start_at_a_factor_of_two_of_the_measured_values(self) -> None:
        def speed(ours: float, native: float) -> str:
            return measurements._speed_result({"ours_ns": ours, "native_ns": native, "spread": 0.05})

        def size(ours: int, native: int) -> str:
            return measurements._size_result({"ours_app_bytes": ours, "native_app_bytes": native})

        self.assertEqual(speed(1_000, 1_999), "▲&nbsp;2.00×&nbsp;faster")
        self.assertEqual(speed(1_000, 2_000), "▲▲&nbsp;2.0×&nbsp;faster")
        self.assertEqual(speed(1_999, 1_000), "▼&nbsp;2.00×&nbsp;slower")
        self.assertEqual(speed(2_000, 1_000), "▼▼&nbsp;2.0×&nbsp;slower")
        self.assertEqual(size(99_999, 50_000), "▼&nbsp;native is smaller by 50&nbsp;KB")
        self.assertEqual(size(100_000, 50_000), "▼▼&nbsp;native is smaller by 50&nbsp;KB")
        self.assertEqual(size(50_000, 99_999), "▲&nbsp;MacDatePicker is smaller by 50&nbsp;KB")
        self.assertEqual(size(50_000, 100_000), "▲▲&nbsp;MacDatePicker is smaller by 50&nbsp;KB")
        self.assertEqual(size(0, 4_000), "▲▲&nbsp;MacDatePicker is smaller by 4&nbsp;KB")

    def test_a_coloured_mark_is_green_or_red_and_its_words_stay_plain(self) -> None:
        def speed(ours: float, native: float) -> str:
            return measurements._speed_result({"ours_ns": ours, "native_ns": native, "spread": 0.05}, coloured=True)

        self.assertEqual(speed(1_000, 3_000), "$\\color{green}{\\textsf{▲▲}}$&nbsp;3.0×&nbsp;faster")
        self.assertEqual(speed(1_100, 1_000), "$\\color{red}{\\textsf{▼}}$&nbsp;1.10×&nbsp;slower")
        self.assertEqual(speed(1_020, 1_000), "–&nbsp;about&nbsp;the&nbsp;same")
        self.assertEqual(measurements._size_result({"native_app_bytes": 51_208, "ours_app_bytes": 782_568}, coloured=True),
                         "$\\color{red}{\\textsf{▼▼}}$&nbsp;native is smaller by 731&nbsp;KB")
        self.assertEqual(measurements._size_result({"native_app_bytes": 5, "ours_app_bytes": 5}, coloured=True),
                         "–&nbsp;the same size")

    def test_the_plain_section_is_the_coloured_one_without_its_colour(self) -> None:
        coloured, plain = measurements.render(sample()), measurements.render(sample(), coloured=False)
        for part in ("$", "\\color", "\\textsf"):
            self.assertIn(part, coloured)
            self.assertNotIn(part, plain)
        self.assertIn("| a new date, redrawn | graphical | 0.010&nbsp;ms | 0.012&nbsp;ms | ▼&nbsp;1.20×&nbsp;slower |", plain)
        self.assertIn("| Sample app | 60&nbsp;KB | 460&nbsp;KB | ▼▼&nbsp;native is smaller by 400&nbsp;KB |", plain)
        self.assertIn("▲ MacDatePicker is better, – about the same, ▼ the native control is better; two triangles "
                      "mean a factor of 2 or more", plain)
        self.assertIn("$\\color{green}{\\textsf{▲}}$ MacDatePicker is better, – about the same, "
                      "$\\color{red}{\\textsf{▼}}$ the native control is better", coloured)
        stripped = coloured
        for colour in (measurements.GREEN, measurements.RED):
            stripped = stripped.replace(f"$\\color{{{colour}}}{{\\textsf{{", "")
        self.assertEqual(stripped.replace("}}$", ""), plain)
        for old in ("🟢", "⚪", "🔴"):
            self.assertNotIn(old, coloured)

    def test_a_narrow_page_never_breaks_a_time_or_a_speed_result(self) -> None:
        data = sample()
        data["extensions"].append({"name": "dayMark", "style": "graphical", "ours_ns": 1_000.0, "native_ns": 1_010.0,
                                   "spread": 0.05})
        for coloured in (True, False):
            rows = [line.split(" | ") for line in measurements.render(data, coloured=coloured).splitlines()
                    if line.startswith("| ") and " ms" in line.replace(measurements.JOINED, " ")]
            self.assertEqual(len(rows), 3)
            for row in rows:
                for cell in row[2:]:
                    self.assertNotIn(" ", cell.removesuffix(" |"), row)

    def test_an_extension_of_two_parts_takes_a_line_for_each(self) -> None:
        self.assertEqual(measurements._extension("minuteInterval"), "`minuteInterval`")
        self.assertEqual(measurements._extension("selectionKind: duration"), "`selectionKind:`<br />`duration`")
        data = sample()
        data["extensions"][0]["name"] = "selectionKind: duration"
        self.assertIn("| `selectionKind:`<br />`duration` | 0.001&nbsp;ms |", measurements.render(data))

    def test_the_extensions_have_one_table_for_each_style_and_no_style_column(self) -> None:
        # A table with a Style column is wider than GitHub's README column (#72).
        data = sample()
        data["extensions"] += [
            {"name": "fieldFormat", "style": "text field", "ours_ns": 500.0, "native_ns": 1_000.0, "spread": 0.05},
            {"name": "dayMark", "style": "graphical", "ours_ns": 900.0, "native_ns": 1_000.0, "spread": 0.05}]
        text = measurements.render(data)
        extensions = text[text.index("### Extensions"):text.index("### Hit targets")]
        graphical, field = extensions.index("In the graphical style:"), extensions.index("In the text field style:")
        self.assertLess(graphical, extensions.index("`minuteInterval`"))
        self.assertLess(extensions.index("`dayMark`"), field)
        self.assertLess(field, extensions.index("`fieldFormat`"))
        self.assertEqual(extensions.count("| Extension | Native | MacDatePicker | Result |"), 2)
        self.assertNotIn("| Style |", extensions)

    def test_the_counts_have_a_sentence_and_no_mark(self) -> None:
        text = measurements.render(sample())
        counts = text[text.index("### Hit targets"):]
        self.assertEqual(counts.count("no score"), 2)
        for mark in (measurements.UP, measurements.SAME, measurements.DOWN, "$"):
            self.assertNotIn(mark, counts)
        smaller = sample()
        smaller["hit_targets"][0]["ours"].update(min_width=10.0, min_height=10.0)
        self.assertIn("10 × 10 pt (native is larger)", measurements.render(smaller))

    def test_a_row_without_its_spread_is_refused(self) -> None:
        parts = copy.deepcopy(PARTS)
        del parts[1]["extensions"][0]["spread"]
        with self.assertRaisesRegex(measurements.MeasurementError, "spread"):
            measurements.merge(parts, dict(ENVIRONMENT))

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
        self.assertIn("| graphical | 7 | 52 |", second)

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

    def test_render_prints_the_coloured_section_and_plain_prints_none_of_the_colour(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            data = Path(folder) / "measurements.json"
            data.write_text(json.dumps(sample()), encoding="utf-8")
            for arguments, text in (([], measurements.render(sample())),
                                    (["--plain"], measurements.render(sample(), coloured=False))):
                output = io.StringIO()
                with contextlib.redirect_stdout(output):
                    self.assertEqual(measurements.main(["render", "--data", str(data), *arguments]), 0)
                self.assertEqual(output.getvalue(), text)


if __name__ == "__main__":
    unittest.main()
