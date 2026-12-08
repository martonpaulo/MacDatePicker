# Task entry points. `make check` is the gate before every commit and what the Validate workflow
# runs on a Mac; on Linux `make build test` builds and tests the rules target alone.

.DEFAULT_GOAL := help

.PHONY: help build test lint format validate speed size demo demo-check check clean

# Any compiler warning fails `build` and `test`: Package.swift turns warnings into errors, and
# scripts/fail-on-warnings.sh fails on any `warning:` line that still points into a project file.
CONFIGURATION ?= debug
SWIFT_SOURCES ?= Sources Tests
# Spotlight skips *.noindex, so the build folder is never indexed.
SWIFT_SCRATCH ?= .build.noindex
export SWIFT_SCRATCH

help: ## List the targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  make %-10s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

build: ## Build (CONFIGURATION=debug|release); fails on any warning in a project file
	@scripts/fail-on-warnings.sh -- swift build -c $(CONFIGURATION) --scratch-path $(SWIFT_SCRATCH)

test: ## Run the Swift Testing suites; fails on any warning
	@scripts/fail-on-warnings.sh -- swift test --scratch-path $(SWIFT_SCRATCH)

lint: ## SwiftLint, then swift-format lint; read-only, fails on any finding
	@swiftlint lint --strict --quiet
	@swift format lint --strict --recursive $(SWIFT_SOURCES) Package.swift

format: ## Rewrite the sources with swift-format (the only target that edits sources)
	@swift format format --in-place --recursive $(SWIFT_SOURCES) Package.swift

validate: ## Repository invariants and the text, link, DRY, sleep and shortcut checks; no compiler, seconds
	@scripts/validate.sh
	@python3 scripts/text_check.py .
	@python3 scripts/issue_links.py .
	@python3 scripts/dry_check.py >/dev/null
	@python3 scripts/sleep_guard.py .
	@python3 scripts/shortcut_check.py .

speed: ## Compare the time of a change and its redraw with the native control's
	@MDP_PERF_TESTS=1 swift test --scratch-path $(SWIFT_SCRATCH) --filter SpeedTests

size: ## Build in release and fail when the compiled package is over its size budget
	@scripts/size_check.sh

demo: ## Open the demo app: every style and capability beside the native control
	@swift run --scratch-path $(SWIFT_SCRATCH) MacDatePickerDemo

demo-check: ## Draw each section of the demo app to .scratch/demo, with no window shown
	@swift run --scratch-path $(SWIFT_SCRATCH) MacDatePickerDemo --self-check

check: build lint test demo-check validate speed size ## Everything a commit needs, stopping at the first failure

clean: ## Remove the SwiftPM build folders
	rm -rf $(SWIFT_SCRATCH) .build
