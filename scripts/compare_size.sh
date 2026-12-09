#!/usr/bin/env bash
# The growth of a sample app with another project's component, measured as `scripts/measure.sh size`
# measures MacDatePicker's: the same app is built in release with and without the component, each
# executable is stripped, and the difference is the growth (#151). The packages, their pinned
# commits and their samples are in scripts/compare/; the result of one package is one JSON file under the build folder, in compare/results/parts.
#
#   scripts/compare_size.sh <package id>
#
# A macOS package is built by SwiftPM, as the Tools package builds MacDatePicker's samples. An iOS
# package is built by xcodebuild for `generic/platform=iOS`, with no signing and no simulator. Only
# SwiftPM's own resolution runs of the other project: no build script, plug-in or macro of it.
set -euo pipefail
cd "$(dirname "$0")/.."

usage() { echo "usage: scripts/compare_size.sh <package id>" >&2; }
[[ $# == 1 ]] || { usage; exit 2; }
[[ $(uname -s) == Darwin ]] || { echo "error: the samples need macOS and Xcode" >&2; exit 1; }

scratch=${SWIFT_SCRATCH:-.build.noindex}
# shellcheck source=scripts/lib/size.sh
. scripts/lib/size.sh

id=$1
results=$scratch/compare/results
work=$scratch/compare/$id
log=$results/logs/$id.log
part=$results/parts/$id.json
mkdir -p "$results/logs" "$results/parts" "$results/resolved"

# The lines of a failed build shown in the job, the whole log being attached.
readonly LOG_TAIL_LINES=40

comparison() { python3 -B scripts/comparison.py "$@"; }
field() { comparison field --id "$id" --key "$1"; }

# Keep the versions SwiftPM resolved, the package's own dependencies included, beside the result.
keep_resolved() {
  if [[ -f $1 ]]; then cp "$1" "$results/resolved/$id.json"; fi
}

# Write the result of a package that did not build, with the first error of its log, and stop.
not_measured() {
  local reason
  reason=$(grep -m 1 -E 'error:|error ' "$log" || true)
  comparison part --id "$id" --failed "the $1 did not build: ${reason:-see the log of the run}" >"$part"
  tail -n "$LOG_TAIL_LINES" "$log" >&2
  echo "error: $id was not measured" >&2
  exit 1
}

# MacDatePicker itself: the two sample apps of `scripts/measure.sh size`.
measure_ours() {
  scripts/measure.sh size
  local size=$scratch/measure/parts/size.json
  comparison part --id "$id" --version "${COMPARE_COMMIT:-$(git rev-parse --short HEAD)}" \
    --without-binary "$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["size"]["native_app_bytes"])' "$size")" \
    --with-binary "$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["size"]["ours_app_bytes"])' "$size")" \
    >"$part"
}

# A macOS package: one SwiftPM package with the two sample apps, built as the Tools package is.
measure_macos() {
  local repository product baseline
  repository=$(field repository)
  product=$(field product)
  baseline=$(field baseline)
  mkdir -p "$work/Sources/Without" "$work/Sources/With"
  cp scripts/compare/shell/macos.swift "$work/Sources/Without/main.swift"
  cp scripts/compare/shell/macos.swift "$work/Sources/With/main.swift"
  cp "scripts/compare/baselines/$baseline.swift" "$work/Sources/Without/Sample.swift"
  cp "scripts/compare/samples/$id.swift" "$work/Sources/With/Sample.swift"
  cat >"$work/Package.swift" <<EOF
// swift-tools-version: 6.4
import PackageDescription

let swiftSettings: [SwiftSetting] = [.swiftLanguageMode(.v6), .defaultIsolation(MainActor.self)]

let package = Package(
    name: "CompareSample",
    platforms: [.macOS(.v27)],
    dependencies: [
        .package(url: "$(field url)", revision: "$(field revision)")
    ],
    targets: [
        .executableTarget(name: "Without", swiftSettings: swiftSettings),
        .executableTarget(
            name: "With",
            dependencies: [.product(name: "$product", package: "${repository##*/}")],
            swiftSettings: swiftSettings
        ),
    ]
)
EOF
  local build=(swift build -c release --package-path "$work" --scratch-path "$work/.build")
  "${build[@]}" --product Without >"$log" 2>&1 || not_measured "sample without the component"
  "${build[@]}" --product With >>"$log" 2>&1 || not_measured "sample with the component"
  local bin bundle resources=0
  bin=$("${build[@]}" --show-bin-path)
  # The resources of a package are folders beside the executable, which an app must ship too.
  while IFS= read -r bundle; do
    resources=$((resources + $(tree_bytes "$bundle")))
  done < <(find "$bin" -maxdepth 1 \( -name '*.bundle' -o -name '*.resources' \))
  keep_resolved "$work/Package.resolved"
  comparison part --id "$id" \
    --without-binary "$(stripped_bytes "$bin/Without")" \
    --with-binary "$(stripped_bytes "$bin/With")" \
    --with-other "$resources" >"$part"
}

# An Xcode project for one iOS sample app in the folder $1, with the package when $2 is `with`.
# The Release settings are those of Xcode's app template that change the size: -O for the whole
# module, dead code stripped. Xcode writes the Info.plist.
ios_project() {
  local project=$1/Sample.xcodeproj
  local build_file="" framework="" dependency="" reference="" objects=""
  if [[ $2 == with ]]; then
    build_file="C0FFEE00000000000000000B"
    framework="$build_file,"
    dependency="packageProductDependencies = (C0FFEE00000000000000000D);"
    reference="packageReferences = (C0FFEE00000000000000000C);"
    objects="
		C0FFEE00000000000000000B = {isa = PBXBuildFile; productRef = C0FFEE00000000000000000D; };
		C0FFEE00000000000000000C = {isa = XCRemoteSwiftPackageReference; repositoryURL = \"$(field url)\"; requirement = {kind = revision; revision = $(field revision); }; };
		C0FFEE00000000000000000D = {isa = XCSwiftPackageProductDependency; package = C0FFEE00000000000000000C; productName = $(field product); };"
  fi
  mkdir -p "$project/xcshareddata/xcschemes"
  cat >"$project/project.pbxproj" <<EOF
// !\$*UTF8*\$!
{
	archiveVersion = 1;
	classes = {};
	objectVersion = 56;
	objects = {
		C0FFEE000000000000000001 = {isa = PBXBuildFile; fileRef = C0FFEE000000000000000003; };
		C0FFEE000000000000000002 = {isa = PBXBuildFile; fileRef = C0FFEE000000000000000004; };
		C0FFEE000000000000000003 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = main.swift; sourceTree = "<group>"; };
		C0FFEE000000000000000004 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = Sample.swift; sourceTree = "<group>"; };
		C0FFEE000000000000000005 = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = Sample.app; sourceTree = BUILT_PRODUCTS_DIR; };
		C0FFEE000000000000000006 = {isa = PBXGroup; children = (C0FFEE000000000000000003, C0FFEE000000000000000004, C0FFEE000000000000000005); sourceTree = "<group>"; };
		C0FFEE000000000000000007 = {isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (C0FFEE000000000000000001, C0FFEE000000000000000002); runOnlyForDeploymentPostprocessing = 0; };
		C0FFEE000000000000000008 = {isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ($framework); runOnlyForDeploymentPostprocessing = 0; };
		C0FFEE000000000000000009 = {isa = PBXNativeTarget; buildConfigurationList = C0FFEE000000000000000010; buildPhases = (C0FFEE000000000000000007, C0FFEE000000000000000008); buildRules = (); dependencies = (); name = Sample; $dependency productName = Sample; productReference = C0FFEE000000000000000005; productType = "com.apple.product-type.application"; };
		C0FFEE00000000000000000A = {isa = PBXProject; attributes = {BuildIndependentTargetsInParallel = 1; LastUpgradeCheck = 1500; }; buildConfigurationList = C0FFEE000000000000000011; compatibilityVersion = "Xcode 14.0"; developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en, Base); mainGroup = C0FFEE000000000000000006; $reference productRefGroup = C0FFEE000000000000000006; projectDirPath = ""; projectRoot = ""; targets = (C0FFEE000000000000000009); };$objects
		C0FFEE000000000000000010 = {isa = XCConfigurationList; buildConfigurations = (C0FFEE000000000000000012); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };
		C0FFEE000000000000000011 = {isa = XCConfigurationList; buildConfigurations = (C0FFEE000000000000000013); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };
		C0FFEE000000000000000012 = {isa = XCBuildConfiguration; buildSettings = {CODE_SIGNING_ALLOWED = NO; CURRENT_PROJECT_VERSION = 1; GENERATE_INFOPLIST_FILE = YES; INFOPLIST_KEY_UILaunchScreen_Generation = YES; MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = example.compare.sample; PRODUCT_NAME = Sample; SWIFT_VERSION = 5.0; TARGETED_DEVICE_FAMILY = "1,2"; }; name = Release; };
		C0FFEE000000000000000013 = {isa = XCBuildConfiguration; buildSettings = {ALWAYS_SEARCH_USER_PATHS = NO; CLANG_ENABLE_MODULES = YES; COPY_PHASE_STRIP = NO; DEAD_CODE_STRIPPING = YES; DEBUG_INFORMATION_FORMAT = dwarf; ENABLE_NS_ASSERTIONS = NO; IPHONEOS_DEPLOYMENT_TARGET = $(field ios_deployment_target); SDKROOT = iphoneos; SWIFT_COMPILATION_MODE = wholemodule; SWIFT_OPTIMIZATION_LEVEL = "-O"; VALIDATE_PRODUCT = YES; }; name = Release; };
	};
	rootObject = C0FFEE00000000000000000A;
}
EOF
  local buildable='<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="C0FFEE000000000000000009" BuildableName="Sample.app" BlueprintName="Sample" ReferencedContainer="container:Sample.xcodeproj"/>'
  cat >"$project/xcshareddata/xcschemes/Sample.xcscheme" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1500" version="1.7">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
    <BuildActionEntries>
      <BuildActionEntry buildForTesting="NO" buildForRunning="YES" buildForProfiling="NO" buildForArchiving="YES" buildForAnalyzing="NO">
        $buildable
      </BuildActionEntry>
    </BuildActionEntries>
  </BuildAction>
  <LaunchAction buildConfiguration="Release">
    <BuildableProductRunnable>$buildable</BuildableProductRunnable>
  </LaunchAction>
  <ArchiveAction buildConfiguration="Release"/>
</Scheme>
EOF
}

# The bytes an iOS app ships: every file of its bundle, with the executable stripped and the
# library of each embedded framework stripped of its local symbols. Prints the stripped executable
# and the rest as two numbers.
ios_app_bytes() {
  local app=$1 total binary framework library
  total=$(tree_bytes "$app")
  total=$((total - $(stat -f %z "$app/Sample")))
  binary=$(stripped_bytes "$app/Sample")
  for framework in "$app"/Frameworks/*.framework; do
    [[ -d $framework ]] || continue
    library=$framework/$(basename "$framework" .framework)
    total=$((total - $(stat -f %z "$library")))
    strip -x -o "$scratch/measure/stripped" "$library"
    total=$((total + $(stat -f %z "$scratch/measure/stripped")))
  done
  echo "$binary $total"
}

# An iOS package: two Xcode projects, built for a generic device with no signing.
measure_ios() {
  local variant sample
  : >"$log"
  for variant in without with; do
    sample=scripts/compare/baselines/$(field baseline).swift
    [[ $variant == with ]] && sample=scripts/compare/samples/$id.swift
    mkdir -p "$work/$variant"
    cp scripts/compare/shell/ios.swift "$work/$variant/main.swift"
    cp "$sample" "$work/$variant/Sample.swift"
    ios_project "$work/$variant" "$variant"
    xcodebuild build -project "$work/$variant/Sample.xcodeproj" -scheme Sample -configuration Release \
      -destination generic/platform=iOS -derivedDataPath "$work/$variant/derived" \
      -clonedSourcePackagesDirPath "$work/packages" CODE_SIGNING_ALLOWED=NO >>"$log" 2>&1 \
      || not_measured "sample $variant the component"
  done
  local without with
  read -r -a without <<<"$(ios_app_bytes "$work/without/derived/Build/Products/Release-iphoneos/Sample.app")"
  read -r -a with <<<"$(ios_app_bytes "$work/with/derived/Build/Products/Release-iphoneos/Sample.app")"
  keep_resolved "$work/with/Sample.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
  comparison part --id "$id" \
    --without-binary "${without[0]}" --without-other "${without[1]}" \
    --with-binary "${with[0]}" --with-other "${with[1]}" >"$part"
}

# The tools of this run, for the merged file.
comparison environment --macos "$(sw_vers -productVersion)" --xcode "$(xcodebuild -version | head -n 1)" \
  --swift "$(swift --version 2>&1 | head -n 1)" >"$results/environment.json"

rm -rf "$work"
platform=$(field platform)
if [[ $id == macdatepicker ]]; then
  measure_ours
elif [[ $platform == macOS ]]; then
  measure_macos
elif [[ $platform == iOS ]]; then
  measure_ios
else
  echo "error: $id has the platform $platform, not macOS or iOS" >&2
  exit 1
fi
cat "$part"
