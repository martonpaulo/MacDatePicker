#!/usr/bin/env bash
# Measure MacDatePicker against the native control, with every extension off, on a Mac
# (docs/architecture.md › Measurements). Each measure writes one JSON part under the build folder;
# `all` runs them all and merges them into docs/measurements.json. `size-report` measures the size
# and prints where the bytes of the sample app with MacDatePicker are, by segment and section (#122).
#
#   scripts/measure.sh speed | size | size-report | extensions | targets | accessibility | all
set -euo pipefail
cd "$(dirname "$0")/.."

usage() { echo "usage: scripts/measure.sh speed | size | size-report | extensions | targets | accessibility | all" >&2; }
[[ $# == 1 ]] || { usage; exit 2; }
[[ $(uname -s) == Darwin ]] || { echo "error: the measurements need macOS, AppKit and the native control" >&2; exit 1; }

scratch=${SWIFT_SCRATCH:-.build.noindex}
parts=$scratch/measure/parts
data=docs/measurements.json
mkdir -p "$parts"

# The tools are the nested package Tools, which depends on the library by path (#48).
tools=(--package-path Tools --scratch-path "$scratch/tools")
build() { swift build -c release "${tools[@]}" --product "$1" >/dev/null; }
binary() { echo "$(swift build -c release "${tools[@]}" --show-bin-path)/$1"; }

# The bytes of an executable with every symbol stripped, as Xcode ships a release app.
stripped_bytes() {
  local copy="$scratch/measure/stripped"
  strip -o "$copy" "$1"
  stat -f %z "$copy"
}

# One measure of the measurement tool: speed, extensions, targets or accessibility.
measure_tool() {
  build MacDatePickerMeasure
  "$(binary MacDatePickerMeasure)" "$1" >"$parts/$1.json"
  echo "measure: $parts/$1.json" >&2
}

# The growth of a sample app: the same window with MacDatePicker in place of the native control.
measure_size() {
  build MeasureSampleNative
  build MeasureSampleMacDatePicker
  local native ours
  native=$(stripped_bytes "$(binary MeasureSampleNative)")
  ours=$(stripped_bytes "$(binary MeasureSampleMacDatePicker)")
  printf '{"size": {"native_app_bytes": %d, "ours_app_bytes": %d}}\n' "$native" "$ours" >"$parts/size.json"
  echo "measure: $parts/size.json" >&2
}

case $1 in
  size) measure_size ;;
  size-report)
    measure_size
    size -m "$(binary MeasureSampleMacDatePicker)"
    cat "$parts/size.json"
    ;;
  speed | extensions | targets | accessibility) measure_tool "$1" ;;
  all)
    # The numbers name the commit they measure, so they must be of that commit alone (#57).
    [[ -z $(git status --porcelain) ]] || { echo "error: measure all needs a clean tree: commit or remove the changes first" >&2; exit 1; }
    rm -f "$parts"/*.json
    measure_size
    for measure in speed extensions targets accessibility; do measure_tool "$measure"; done
    python3 scripts/measurements.py merge --out "$data" \
      --macos "$(sw_vers -productVersion)" \
      --xcode "$(xcodebuild -version | head -n 1)" \
      --swift "$(swift --version 2>&1 | head -n 1)" \
      --commit "$(git rev-parse --short HEAD)" \
      "$parts"/*.json
    echo "measure: $data" >&2
    ;;
  *) usage; exit 2 ;;
esac
