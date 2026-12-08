#!/usr/bin/env bash
# The compiled size of the package: the code and data of its two modules in a release build, as an
# app that links them receives them. Fails over the budget of docs/product.md.
set -euo pipefail
cd "$(dirname "$0")/.."

readonly BUDGET_BYTES=524288 # 512 KiB; docs/product.md, "Size on disk"
scratch=${SWIFT_SCRATCH:-.build.noindex}

swift build -c release --scratch-path "$scratch" >/dev/null

# The code and data of one object file, from the second line of `size`.
bytes_of() { size "$1" | awk 'NR == 2 { print $1 + $2 }'; }

total=0
for module in MacDatePicker MacDatePickerKit; do
  # One build system links each module into one object and also keeps a stub of the same name:
  # the largest is the module. Another keeps one object per source file in `<module>.build`.
  bytes=0
  while IFS= read -r object; do
    found=$(bytes_of "$object")
    (( found > bytes )) && bytes=$found
  done < <(find "$scratch" -name "$module.o" -path '*elease*')
  if (( bytes == 0 )); then
    while IFS= read -r object; do
      bytes=$((bytes + $(bytes_of "$object")))
    done < <(find "$scratch" -name '*.o' -path "*elease*/$module.build/*")
  fi
  (( bytes > 0 )) || { echo "error: no release object for $module under $scratch" >&2; exit 1; }
  echo "size: $module $bytes bytes of code and data" >&2
  total=$((total + bytes))
done

echo "size: $total of $BUDGET_BYTES bytes" >&2
(( total <= BUDGET_BYTES )) || { echo "error: the package is over its size budget" >&2; exit 1; }
