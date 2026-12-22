#!/usr/bin/env bash
# Runs the test suites on the oldest macOS the package supports, which has no Xcode that builds it
# (#191): one Mac with the pinned Xcode packs the built tests, and a Mac with the older system runs
# them. Both check the repository out at the same path, as some tests read the sources.
#
#   minimum_macos_tests.sh pack FOLDER   build the tests and copy them, with what runs them
#   minimum_macos_tests.sh run FOLDER    run the packed tests
#
# Exit status: 0 the tests pass, 1 one fails or a part is missing, 2 wrong use.
set -euo pipefail

usage() { sed -n '2,9p' "$0" >&2; exit 2; }
[[ $# -eq 2 ]] || usage
mkdir -p "$2"
# Given the bundle's path in any place but the first, the helper runs no test and still exits with 0,
# so `run` also asks for the line that counts the tests.
folder=$(cd "$2" && pwd)
readonly folder
readonly suites=(MacDatePickerKitTests MacDatePickerTests)

case $1 in
  pack)
    scratch=${SWIFT_SCRATCH:-.build.noindex}
    swift build --build-tests --scratch-path "$scratch"
    products=$(swift build --build-tests --scratch-path "$scratch" --show-bin-path)
    developer=$(xcode-select -p)
    platform="$developer/Platforms/MacOSX.platform/Developer"
    frameworks="$platform/Library/Frameworks"
    private_frameworks="$platform/Library/PrivateFrameworks"
    libraries="$platform/usr/lib"
    mkdir -p "$folder/frameworks" "$folder/libraries"
    for suite in "${suites[@]}"; do
      cp -R "$products/$suite.xctest" "$folder/"
      # What the compiler wrote, whatever a manifest says: no built part asks for more than the minimum.
      asked=$(xcrun vtool -show-build "$folder/$suite.xctest/Contents/MacOS/$suite" | awk '$1 == "minos" {print $2}' | sort -u)
      [[ $asked == 26.0 ]] || { echo "error: $suite asks for macOS ${asked:-unknown}, not 26.0" >&2; exit 1; }
    done
    cp "$developer/Toolchains/XcodeDefault.xctoolchain/usr/libexec/swift/pm/swiftpm-testing-helper" "$folder/"
    cp -R "$frameworks"/{Testing,_Testing_*,XCTest,XCUIAutomation}.framework "$private_frameworks"/*.framework \
      "$folder/frameworks/"
    cp "$libraries"/*.dylib "$folder/libraries/"
    ;;
  run)
    sw_vers
    for suite in "${suites[@]}"; do
      log="$folder/$suite.log"
      status=0
      DYLD_FRAMEWORK_PATH="$folder/frameworks" DYLD_LIBRARY_PATH="$folder/libraries" \
        "$folder/swiftpm-testing-helper" --test-bundle-path "$folder/$suite.xctest/Contents/MacOS/$suite" \
        --testing-library swift-testing >"$log" 2>&1 || status=$?
      grep -E 'recorded an issue|Test run with' "$log" || true
      [[ $status -eq 0 ]] || { tail -40 "$log" >&2; echo "error: $suite failed" >&2; exit 1; }
      grep -qE 'Test run with [1-9][0-9]* tests' "$log" || { cat "$log" >&2; echo "error: $suite ran no test" >&2; exit 1; }
    done
    ;;
  *) usage ;;
esac
