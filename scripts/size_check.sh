#!/usr/bin/env bash
# The size of the package as an app pays for it: the bytes a sample app gains when it shows
# MacDatePicker in place of the native control, both built in release and stripped, as the README
# publishes it (`scripts/measure.sh size`). Fails over the budget of docs/product.md (#48).
set -euo pipefail
cd "$(dirname "$0")/.."

readonly BUDGET_BYTES=786432 # 768 KiB; docs/product.md, "Size on disk"
scratch=${SWIFT_SCRATCH:-.build.noindex}
part=$scratch/measure/parts/size.json

scripts/measure.sh size 2>/dev/null
read -r native ours < <(python3 -c '
import json, sys
size = json.load(open(sys.argv[1]))["size"]
print(size["native_app_bytes"], size["ours_app_bytes"])' "$part")
[[ $native =~ ^[0-9]+$ && $ours =~ ^[0-9]+$ ]] || { echo "error: $part holds no sizes" >&2; exit 1; }
(( ours > native )) || { echo "error: the sample app with MacDatePicker is not larger than the native one" >&2; exit 1; }

growth=$((ours - native))
echo "size: the native sample app is $native bytes, and $ours bytes with MacDatePicker" >&2
echo "size: $growth of $BUDGET_BYTES bytes" >&2
(( growth <= BUDGET_BYTES )) || { echo "error: the package is over its size budget" >&2; exit 1; }
