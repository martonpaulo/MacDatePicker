#!/usr/bin/env bash
# Build the DocC catalog of the control target with no package dependency: the compiler writes the
# symbol graphs and Xcode's docc converts them with the catalog (#25). A warning in the catalog fails,
# and so does any warning in the Swift sources beyond the known ones.
# macOS only, as the control target.
set -euo pipefail
cd "$(dirname "$0")/.."

scratch=${SWIFT_SCRATCH:-.build.noindex}/docs
graphs="$scratch/symbol-graphs"
module_graphs="$scratch/module-graphs"
# The compiler's graphs stay: a build with nothing to compile writes none, so a second run on an
# unchanged tree would find no graph.
rm -rf "$module_graphs" "$scratch/MacDatePicker.doccarchive"
mkdir -p "$graphs" "$module_graphs"

# A scratch folder of its own: the symbol graph flags would otherwise rebuild the main build.
swift build --scratch-path "$scratch/build" --target MacDatePicker \
  -Xswiftc -emit-symbol-graph -Xswiftc -emit-symbol-graph-dir -Xswiftc "$PWD/$graphs" >/dev/null

# The graphs of the control module and of its extensions to other modules, as its last compile
# wrote them: an extension the sources no longer make leaves its old graph behind (#175). The rules
# target has no catalog and is not documented here.
python3 -B scripts/public_symbols.py collect "$graphs" "$module_graphs" \
  || { echo "error: no symbol graph for MacDatePicker" >&2; exit 1; }

# The public surface is the committed list: a removed, renamed, changed or added public symbol
# fails until docs/public-symbols.txt is written again on purpose (#54).
python3 -B scripts/public_symbols.py check "$module_graphs"

# Known warnings in the documentation comments of the Swift sources, which may only go down: none
# since every parameter has a description (#34). A warning in the catalog's own articles always fails.
readonly SOURCE_WARNING_BUDGET=0

log="$scratch/docc.log"
xcrun docc convert Sources/MacDatePicker/MacDatePicker.docc \
  --additional-symbol-graph-dir "$module_graphs" \
  --fallback-display-name MacDatePicker \
  --fallback-bundle-identifier macdatepicker.MacDatePicker \
  --output-path "$scratch/MacDatePicker.doccarchive" >"$log" 2>&1 || { cat "$log" >&2; exit 1; }

# Each warning once, as its message and the place it points to.
# A warning with no place counts as one of the catalog.
warnings=$(awk '
  /^warning:/ { if (message != "") print message " (no place)"; message = $0; next }
  message != "" && /-->/ { print message " " $2; message = "" }
  END { if (message != "") print message " (no place)" }
' "$log" | sort -u)
source_count=0
catalog_count=0
while IFS= read -r warning; do
  [[ -z $warning ]] && continue
  echo "docs: $warning" >&2
  if [[ $warning == *.swift:* ]]; then
    source_count=$((source_count + 1))
  else
    catalog_count=$((catalog_count + 1))
  fi
done <<< "$warnings"

(( catalog_count == 0 )) || { cat "$log" >&2; echo "error: the catalog has $catalog_count DocC warning(s)" >&2; exit 1; }
if (( source_count > SOURCE_WARNING_BUDGET )); then
  cat "$log" >&2
  echo "error: $source_count DocC warnings in the Swift sources, over the budget of $SOURCE_WARNING_BUDGET" >&2
  exit 1
fi
echo "docs: the catalog builds; $source_count of $SOURCE_WARNING_BUDGET known warnings in the Swift sources" >&2
