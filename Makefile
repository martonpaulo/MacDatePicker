# Task entry points. `make check` is the gate before every commit and what the Validate workflow
# runs on a Mac; on Linux `make build test` builds and tests the rules target alone.

.DEFAULT_GOAL := help

.PHONY: help build test lint format validate speed size docs demo demo-check readme-pictures check clean \
	measure measure-speed measure-size size-report measure-extensions measure-targets measure-accessibility \
	measure-readme measure-check captures release-check

# Any compiler warning fails `build` and `test`: SWIFT_STRICT turns warnings into errors here, in
# the project's own gate and never in the released manifest (#48), and scripts/fail-on-warnings.sh
# fails on any `warning:` line that still points into a project file.
CONFIGURATION ?= debug
SWIFT_SOURCES ?= Sources Tests Tools/Sources
SWIFT_STRICT ?= -Xswiftc -warnings-as-errors
# The demo app and the measurement tools: the nested package Tools, built in its own folder.
TOOLS ?= --package-path Tools --scratch-path $(SWIFT_SCRATCH)/tools
# Spotlight skips *.noindex, so the build folder is never indexed.
SWIFT_SCRATCH ?= .build.noindex
export SWIFT_SCRATCH

help: ## List the targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  make %-10s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

build: ## Build (CONFIGURATION=debug|release); fails on any warning in a project file
	@scripts/fail-on-warnings.sh -- swift build -c $(CONFIGURATION) --scratch-path $(SWIFT_SCRATCH) $(SWIFT_STRICT)
ifeq ($(shell uname -s),Darwin)
	@scripts/fail-on-warnings.sh -- swift build -c $(CONFIGURATION) $(TOOLS)
endif

test: ## Run the Swift Testing suites; fails on any warning
	@scripts/fail-on-warnings.sh -- swift test --scratch-path $(SWIFT_SCRATCH) $(SWIFT_STRICT)

lint: ## SwiftLint, then swift-format lint; read-only, fails on any finding
	@swiftlint lint --strict --quiet
	@swift format lint --strict --recursive $(SWIFT_SOURCES) Package.swift Tools/Package.swift

format: ## Rewrite the sources with swift-format (the only target that edits sources)
	@swift format format --in-place --recursive $(SWIFT_SOURCES) Package.swift Tools/Package.swift

validate: ## Repository invariants and the text, link, DRY, sleep, shortcut and capture checks; no compiler, seconds
	@scripts/validate.sh
	@python3 -B scripts/import_check.py
	@python3 scripts/text_check.py .
	@python3 scripts/header_check.py
	@python3 scripts/issue_links.py .
	@python3 scripts/dry_check.py >/dev/null
	@python3 scripts/sleep_guard.py .
	@python3 scripts/shortcut_check.py .
	@python3 -B scripts/doc_examples_check.py
	@python3 -B scripts/picture_check.py
	@python3 -B scripts/capture_check.py
	@python3 -B -m unittest discover -q -s scripts -p 'test_*.py'
	@python3 -B scripts/measurements.py check
	@python3 -B scripts/comparison.py check

speed: ## Compare the time of a change and its redraw with the native control's; fails unless all six ran (#57, #61)
	@mkdir -p $(SWIFT_SCRATCH)
	@MDP_PERF_TESTS=1 swift test --scratch-path $(SWIFT_SCRATCH) $(SWIFT_STRICT) --filter SpeedTests \
		>$(SWIFT_SCRATCH)/speed.log 2>&1; status=$$?; cat $(SWIFT_SCRATCH)/speed.log; [ $$status = 0 ] || exit $$status; \
		lines=$$(grep -c '^speed: ' $(SWIFT_SCRATCH)/speed.log || true); \
		[ "$$lines" = 6 ] || { echo "error: make speed printed $$lines speed: lines, not 6" >&2; exit 1; }

size: ## Fail when an app gains more than the size budget by showing MacDatePicker in place of the native control
	@scripts/size_check.sh

docs: ## Build the DocC catalog of the control target; fails on a catalog warning or a new source warning (macOS)
	@scripts/docs_check.sh

demo: ## Open the demo app: every style and capability beside the native control
	@swift run $(TOOLS) MacDatePickerDemo

demo-check: ## Draw each section of the demo app to .scratch/demo, with no window shown
	@swift run $(TOOLS) MacDatePickerDemo --self-check

readme-pictures: ## Write the README's pictures to docs/readme, in the light appearance, with no window shown (macOS)
	@swift run $(TOOLS) MacDatePickerDemo --readme-pictures docs/readme

# The measurements against the native control (#15). Each runs on a Mac and writes one JSON part
# under $(SWIFT_SCRATCH)/measure/parts; `measure` runs them all into docs/measurements.json.
measure-speed: ## Time a change and its redraw against the native control, every extension off
	@scripts/measure.sh speed

measure-size: ## The growth in bytes of a sample app that shows MacDatePicker in place of the native control
	@scripts/measure.sh size

size-report: ## Where the bytes of the sample app with MacDatePicker are, by segment and section, and its growth
	@scripts/measure.sh size-report

measure-extensions: ## One line per extension: its time with it turned on alone, against the native control
	@scripts/measure.sh extensions

measure-targets: ## The count and the smallest size of the controls a pointer acts on, against the native control
	@scripts/measure.sh targets

measure-accessibility: ## The count of accessibility elements, against the native control
	@scripts/measure.sh accessibility

measure: ## Every measurement, merged into docs/measurements.json
	@scripts/measure.sh all

measure-readme: ## Write the README's measurement section from docs/measurements.json
	@python3 -B scripts/measurements.py write

measure-check: ## Fail when the README's measurement section differs from docs/measurements.json
	@python3 -B scripts/measurements.py check

captures: demo-check ## The side-by-side captures: each demo section, native beside MacDatePicker, in .scratch/demo

release-check: ## Rehearse a release (VERSION=X.Y.Z): the version, the tags and the notes; makes no tag
	@python3 -B scripts/release.py check --version "$(VERSION)" --dry-run

check: build lint test demo-check docs validate speed size ## Everything a commit needs, stopping at the first failure

clean: ## Remove the SwiftPM build folders
	rm -rf $(SWIFT_SCRATCH) .build
