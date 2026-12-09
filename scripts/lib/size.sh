# shellcheck shell=bash
# The size of a built app, for scripts/measure.sh and scripts/compare_size.sh, so both count bytes
# the same way (#151). A script sets `scratch`, its build folder, and sources this file:
#   . "$(dirname "$0")/lib/size.sh"
: "${scratch:?set scratch, the build folder, before this file is sourced}"

# The bytes of an executable with every symbol stripped, as Xcode ships a release app.
stripped_bytes() {
  local copy="$scratch/measure/stripped"
  mkdir -p "$scratch/measure"
  strip -o "$copy" "$1"
  stat -f %z "$copy"
}

# The bytes of every file under each folder given; 0 with no folder.
tree_bytes() {
  local total=0 bytes
  [[ $# -gt 0 ]] || { echo 0; return; }
  while IFS= read -r bytes; do
    total=$((total + bytes))
  done < <(find "$@" -type f -exec stat -f %z {} +)
  echo "$total"
}
