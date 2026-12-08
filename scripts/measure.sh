#!/usr/bin/env bash
# Measure MacDatePicker against the native control, with every extension off, on a Mac
# (docs/architecture.md › Measurements). Each measure writes one JSON part under the build folder;
# `all` runs them all and merges them into docs/measurements.json.
#
#   scripts/measure.sh speed | size | extensions | targets | accessibility | all
set -euo pipefail
cd "$(dirname "$0")/.."

usage() { echo "usage: scripts/measure.sh speed | size | extensions | targets | accessibility | all" >&2; }
[[ $# == 1 ]] || { usage; exit 2; }
[[ $(uname -s) == Darwin ]] || { echo "error: the measurements need macOS, AppKit and the native control" >&2; exit 1; }

package=scripts/measure
scratch=${SWIFT_SCRATCH:-.build.noindex}/measure
parts=$scratch/parts
data=docs/measurements.json
mkdir -p "$parts"

build() { swift build -c release --package-path "$package" --scratch-path "$scratch" --product "$1" >/dev/null; }
binary() { echo "$(swift build -c release --package-path "$package" --scratch-path "$scratch" --show-bin-path)/$1"; }

# The bytes of an executable with every symbol stripped, as Xcode ships a release app.
stripped_bytes() {
  local copy="$scratch/stripped"
  strip -o "$copy" "$1"
  stat -f %z "$copy"
}

# One measure of the Measure tool: speed, extensions, targets or accessibility.
measure_tool() {
  build Measure
  "$(binary Measure)" "$1" >"$parts/$1.json"
  echo "measure: $parts/$1.json" >&2
}

# The growth of a sample app: the same window with MacDatePicker in place of the native control.
measure_size() {
  build SampleNative
  build SampleMacDatePicker
  local native ours
  native=$(stripped_bytes "$(binary SampleNative)")
  ours=$(stripped_bytes "$(binary SampleMacDatePicker)")
  printf '{"size": {"native_app_bytes": %d, "ours_app_bytes": %d}}\n' "$native" "$ours" >"$parts/size.json"
  echo "measure: $parts/size.json" >&2
}

case $1 in
  size) measure_size ;;
  speed | extensions | targets | accessibility) measure_tool "$1" ;;
  all)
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
