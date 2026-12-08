#!/usr/bin/env bash
# Build the DocC catalog of the control target with no package dependency: the compiler writes the
# symbol graphs and Xcode's docc converts them with the catalog. Any DocC warning fails (#25).
# macOS only, as the control target.
set -euo pipefail
cd "$(dirname "$0")/.."

scratch=${SWIFT_SCRATCH:-.build.noindex}/docs
graphs="$scratch/symbol-graphs"
module_graphs="$scratch/module-graphs"
rm -rf "$graphs" "$module_graphs" "$scratch/MacDatePicker.doccarchive"
mkdir -p "$graphs" "$module_graphs"

# A scratch folder of its own: the symbol graph flags would otherwise rebuild the main build.
swift build --scratch-path "$scratch/build" --target MacDatePicker \
  -Xswiftc -emit-symbol-graph -Xswiftc -emit-symbol-graph-dir -Xswiftc "$PWD/$graphs" >/dev/null

# The graphs of the control module and of its extensions to other modules; the rules target has
# no catalog and is not documented here.
find "$graphs" \( -name 'MacDatePicker.symbols.json' -o -name 'MacDatePicker@*.symbols.json' \) \
  -exec cp {} "$module_graphs" \;
[[ -f $module_graphs/MacDatePicker.symbols.json ]] || { echo "error: no symbol graph for MacDatePicker" >&2; exit 1; }

xcrun docc convert Sources/MacDatePicker/MacDatePicker.docc \
  --additional-symbol-graph-dir "$module_graphs" \
  --fallback-display-name MacDatePicker \
  --fallback-bundle-identifier macdatepicker.MacDatePicker \
  --output-path "$scratch/MacDatePicker.doccarchive" \
  --warnings-as-errors
echo "docs: the catalog builds with no warning" >&2
