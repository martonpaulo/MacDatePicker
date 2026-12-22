#!/usr/bin/env bash
# Repository invariants that need no compiler: the agent rules alias, the promises of the product
# definition that a file can show (no dependency, no bundled asset), and the changelog's shape.
set -euo pipefail
cd "$(dirname "$0")/.."

failures=0
fail() { echo "error: $1" >&2; failures=$((failures + 1)); }

[[ -L CLAUDE.md && $(readlink CLAUDE.md) == AGENTS.md ]] || fail "CLAUDE.md must be a symlink to AGENTS.md"

# The rules target imports only Foundation: scripts/import_check.py, in `make validate` (#63).

# docs/product.md: no dependencies, and no colour or font assets of its own.
if grep -qF '.package(' Package.swift; then fail "Package.swift declares a package dependency; the product has none"; fi
if grep -qF 'resources:' Package.swift; then fail "Package.swift bundles resources; the product ships no asset of its own"; fi

# The minimum platform is macOS 26 (#191): both manifests say so, and no source asks for more.
grep -qF '.macOS(.v26)' Package.swift || fail "Package.swift must declare platforms: .macOS(.v26) (#191)"
grep -qF '.macOS(.v26)' Tools/Package.swift || fail "Tools/Package.swift must declare platforms: .macOS(.v26) (#191)"
if grep -rnE '@available[(].*macOS[^)]*[^0-9.](2[7-9]|[3-9][0-9])' Sources Tools; then
  fail "a source asks for more than macOS 26 (#191)"
fi

# .spi.yml: the Swift Package Index builds the documentation of targets that Package.swift
# declares, and the control's targets build only on a Mac, so the build runs on macOS with SwiftPM
# (#26). The index reads the manifest on Linux with SPI_PROCESSING set (#29), so Package.swift must
# read that variable; the rules job of validate.yml checks what a read then lists.
doc_targets=$(sed -n 's/^ *- *documentation_targets: *\[\(.*\)\] *$/\1/p' .spi.yml | tr -d ' ' | tr ',' '\n')
[[ -n $doc_targets ]] || fail ".spi.yml names no documentation_targets"
while IFS= read -r target; do
  [[ -z $target ]] && continue
  grep -qF "name: \"$target\"" Package.swift || fail ".spi.yml documents $target, which Package.swift does not declare"
done <<< "$doc_targets"
grep -qE '^ +platform: macos-spm$' .spi.yml || fail ".spi.yml must build the documentation with platform: macos-spm"
grep -qF 'Context.environment["SPI_PROCESSING"]' Package.swift \
  || fail "Package.swift must declare the control's product when SPI_PROCESSING is set (#29)"

# docs/architecture.md: the field view reads its rule through FieldSource, never a rule itself:
# it makes no rule or source and calls no rule's function (#65). Its owner gives it the source.
if grep -nE 'DateFieldEditing[(]|DateFieldSegments[(]|DurationField[(]|DateFieldSource[(]|DurationFieldSource[(]|(DateFieldEditing|DateFieldSegments|DurationField)[.][a-z]' \
    Sources/MacDatePicker/Field/DateFieldView*.swift; then
  fail "a DateFieldView file makes or calls a field rule; the view reads its rule through FieldSource (#65)"
fi

# docs/architecture.md: SwiftUI stays in its folder, so the AppKit control builds without it (#65).
while IFS= read -r file; do
  fail "$file imports SwiftUI; only Sources/MacDatePicker/SwiftUI/ may"
done < <(grep -rlE '^import SwiftUI' Sources --include='*.swift' | grep -v '^Sources/MacDatePicker/SwiftUI/' | sort)

# docs/architecture.md: one Xcode version, owned by XCODE_VERSION in validate.yml (#65).
xcode=$(sed -n 's/^  XCODE_VERSION: "\(.*\)"$/\1/p' .github/workflows/validate.yml)
[[ -n $xcode ]] || fail ".github/workflows/validate.yml sets no XCODE_VERSION"
for workflow in measure compare; do
  measured=$(sed -n 's/^ *XCODE_VERSION: "\(.*\)"$/\1/p' ".github/workflows/$workflow.yml")
  [[ $measured == "$xcode" ]] || fail ".github/workflows/$workflow.yml uses Xcode ${measured:-none}, validate.yml $xcode"
done
while IFS= read -r line; do
  fail "$line names another Xcode than $xcode, the XCODE_VERSION of validate.yml"
done < <(grep -noE 'Xcode [0-9]+[.][0-9]+([.][0-9]+)?' README.md docs/architecture.md | grep -vF "Xcode $xcode")

# A dispatchable workflow with a concurrency group ends the group with its `proof` input, so N
# proof dispatches of one ref each finish instead of cancelling one another (#183).
for workflow in .github/workflows/*.yml; do
  grep -qE '^  workflow_dispatch:' "$workflow" || continue
  grep -qE '^concurrency:' "$workflow" || continue
  grep -qE '^  group: .*-[$][{][{] inputs[.]proof [}][}]$' "$workflow" \
    || fail "$workflow can be dispatched but its concurrency group does not end with \${{ inputs.proof }} (#183)"
  grep -qE '^      proof:$' "$workflow" || fail "$workflow declares no workflow_dispatch input proof (#183)"
done

# docs/architecture.md: every view of the control inherits PickerPartView, which alone inherits
# NSView (#56).
while IFS= read -r match; do
  [[ -z $match ]] && continue
  [[ ${match%%:*} == Sources/MacDatePicker/PickerPartView.swift ]] && continue
  fail "${match%%:*} declares a view that inherits NSView; a view of the control inherits PickerPartView"
done < <(grep -rEn --include='*.swift' 'class [A-Za-z]+ *: *NSView([ ,{]|$)' Sources/MacDatePicker || true)

# docs/architecture.md: the control target decides nothing about dates. A view that adds to a date
# or takes one apart writes a rule the Linux tests never reach (#64). The two files allowed read
# the week of the public `selectedWeekOfYear`, which is the value's own form, not a rule.
while IFS= read -r file; do
  case $file in
    Sources/MacDatePicker/Control/MacDatePickerControl.swift | Sources/MacDatePicker/SwiftUI/MacDatePickerHost.swift) continue ;;
  esac
  if grep -qE 'date\(byAdding:|dateComponents\(' "$file"; then
    fail "$file builds or takes apart a date; call a rule of Sources/MacDatePickerKit instead (#64)"
  fi
done < <(find Sources/MacDatePicker -name '*.swift' | sort)

unreleased=$(grep -c '^## \[Unreleased\]$' CHANGELOG.md || true)
[[ $unreleased == 1 ]] || fail "CHANGELOG.md needs exactly one ## [Unreleased] heading, found $unreleased"

if (( failures > 0 )); then
  echo "validate: $failures failure(s)" >&2
  exit 1
fi
echo "validate: ok" >&2
