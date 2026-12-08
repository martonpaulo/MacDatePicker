#!/usr/bin/env bash
# Repository invariants that need no compiler: the agent rules alias, the rules target's imports,
# the promises of the product definition that a file can show (no dependency, no bundled asset),
# and the changelog's shape.
set -euo pipefail
cd "$(dirname "$0")/.."

failures=0
fail() { echo "error: $1" >&2; failures=$((failures + 1)); }

[[ -L CLAUDE.md && $(readlink CLAUDE.md) == AGENTS.md ]] || fail "CLAUDE.md must be a symlink to AGENTS.md"

# The rules target builds on Linux, so it imports Foundation and nothing else.
while IFS= read -r line; do
  module=${line#import }
  [[ $module == Foundation ]] || fail "Sources/MacDatePickerKit imports $module; it may import only Foundation"
done < <(cat Sources/MacDatePickerKit/*.swift | grep -oE '^import [A-Za-z]+' | sort -u)

# docs/product.md: no dependencies, and no colour or font assets of its own.
if grep -qF '.package(' Package.swift; then fail "Package.swift declares a package dependency; the product has none"; fi
if grep -qF 'resources:' Package.swift; then fail "Package.swift bundles resources; the product ships no asset of its own"; fi

# docs/architecture.md: the field view reads its rule through FieldSource, never a rule itself.
if grep -qF 'DateFieldEditing(' Sources/MacDatePicker/Field/DateFieldView*.swift; then
  fail "a DateFieldView file makes a DateFieldEditing; the view reads its rule through FieldSource"
fi

unreleased=$(grep -c '^## \[Unreleased\]$' CHANGELOG.md || true)
[[ $unreleased == 1 ]] || fail "CHANGELOG.md needs exactly one ## [Unreleased] heading, found $unreleased"

if (( failures > 0 )); then
  echo "validate: $failures failure(s)" >&2
  exit 1
fi
echo "validate: ok" >&2
