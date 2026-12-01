#!/usr/bin/env bats
# Integration tests for the swift bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "swift: exits silently when no Package.swift" {
  bar_run swift "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "swift: renders Swift with tools version from Package.swift" {
  printf '// swift-tools-version: 5.9\nimport PackageDescription\n' \
    > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Swift"* ]] || false
  [[ "$BAR_OUTPUT" == *"5.9"* ]] || false
}

@test "swift: renders Vapor from Package.resolved" {
  printf '// swift-tools-version: 5.9\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' \
    '{"pins":[{"identity":"vapor","state":{"version":"4.89.0"}}],"version":2}' \
    > "$FAKE_PROJ/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Vapor"* ]] || false
  [[ "$BAR_OUTPUT" == *"4.89.0"* ]] || false
}

@test "swift: no Vapor segment when Package.resolved absent" {
  printf '// swift-tools-version: 5.9\n' > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Vapor"* ]] || false
}

@test "swift: renders Hummingbird when in Package.resolved" {
  printf 'import PackageDescription\nlet package = Package(name: "x")\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '{"pins":[{"identity":"hummingbird","location":"https://github.com/hummingbird-project/hummingbird"}]}' \
    > "$FAKE_PROJ/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Hummingbird"* ]] || false
}

@test "swift: renders Alamofire when in Package.resolved" {
  printf 'import PackageDescription\nlet package = Package(name: "x")\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '{"pins":[{"identity":"alamofire","location":"https://github.com/Alamofire/Alamofire"}]}' \
    > "$FAKE_PROJ/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Alamofire"* ]] || false
}

@test "swift: renders Swift Testing when swift-testing dep present" {
  printf 'import PackageDescription\nlet package = Package(name: "x", targets: [.testTarget(name: "xTests", dependencies: [])])\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '{"pins":[{"identity":"swift-testing","location":"https://github.com/apple/swift-testing"}]}' \
    > "$FAKE_PROJ/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Swift Testing"* ]] || false
}

@test "swift: renders XCTest when testTarget exists and no Swift Testing" {
  printf 'import PackageDescription\nlet package = Package(name: "x", targets: [.testTarget(name: "xTests", dependencies: [])])\n' > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"XCTest"* ]] || false
}

@test "swift: Quick suppresses XCTest when both present" {
  printf 'import PackageDescription\nlet package = Package(name: "x", targets: [.testTarget(name: "xTests", dependencies: [])])\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '{"pins":[{"identity":"quick","location":"https://github.com/Quick/Quick"}]}' \
    > "$FAKE_PROJ/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Quick"* ]] || false
  [[ "$BAR_OUTPUT" != *"XCTest"* ]] || false
}

@test "swift: renders SwiftLint when config present" {
  printf 'import PackageDescription\nlet package = Package(name: "x")\n' > "$FAKE_PROJ/Package.swift"
  printf 'disabled_rules: []\n' > "$FAKE_PROJ/.swiftlint.yml"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SwiftLint"* ]] || false
}

@test "swift: renders SwiftFormat when config present" {
  printf 'import PackageDescription\nlet package = Package(name: "x")\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '--indent 4' > "$FAKE_PROJ/.swiftformat"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SwiftFormat"* ]] || false
}

@test "swift: renders TCA when ComposableArchitecture in Package.swift" {
  printf 'import PackageDescription\nlet package = Package(name: "x", dependencies: [.package(url: "https://github.com/pointfreeco/swift-composable-architecture", from: "1.0.0")])\n' > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"TCA"* ]] || false
}

@test "swift: no TCA segment when ComposableArchitecture absent" {
  printf 'import PackageDescription\nlet package = Package(name: "x")\n' > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"TCA"* ]] || false
}

@test "swift: renders Firebase when firebase-ios-sdk in Package.swift" {
  printf 'import PackageDescription\nlet package = Package(name: "x", dependencies: [.package(url: "https://github.com/firebase/firebase-ios-sdk", from: "10.0.0")])\n' > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Firebase"* ]] || false
}

@test "swift: renders Firebase when firebase in package URL" {
  printf 'import PackageDescription\nlet package = Package(name: "x", dependencies: [.package(url: "https://github.com/example/firebase-mypackage", from: "1.0.0")])\n' > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Firebase"* ]] || false
}

@test "swift: no Firebase segment when firebase absent" {
  printf 'import PackageDescription\nlet package = Package(name: "x")\n' > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Firebase"* ]] || false
}

@test "swift: TCA and Firebase coexist with Alamofire" {
  printf 'import PackageDescription\nlet package = Package(name: "x", dependencies: [.package(url: "https://github.com/pointfreeco/swift-composable-architecture", from: "1.0.0"), .package(url: "https://github.com/firebase/firebase-ios-sdk", from: "10.0.0")])\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '{"pins":[{"identity":"alamofire","location":"https://github.com/Alamofire/Alamofire"}]}' \
    > "$FAKE_PROJ/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"TCA"* ]] || false
  [[ "$BAR_OUTPUT" == *"Firebase"* ]] || false
  [[ "$BAR_OUTPUT" == *"Alamofire"* ]] || false
}

# ── BOTTOMLINE_SIGNAL_DIR support ─────────────────────────────────────────────

@test "swift: renders from nested Package.swift when BOTTOMLINE_SIGNAL_DIR points to subdir" {
  mkdir -p "$FAKE_PROJ/Core"
  printf '// swift-tools-version: 5.9\n' > "$FAKE_PROJ/Core/Package.swift"
  bar_run swift "$FAKE_PROJ" 0 "" "" "$FAKE_PROJ/Core"
  [[ "$BAR_OUTPUT" == *"Swift"* ]] || false
  [[ "$BAR_OUTPUT" == *"5.9"* ]] || false
}

@test "swift: exits silently when SIGNAL_DIR set but Package.swift absent from it" {
  mkdir -p "$FAKE_PROJ/Empty"
  bar_run swift "$FAKE_PROJ" 0 "" "" "$FAKE_PROJ/Empty"
  local stripped; stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

# ── Xcode project (*.xcodeproj, no Package.swift) ────────────────────────────

@test "swift: renders Swift for Xcode project with no Package.swift" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf 'PBXProject\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Swift"* ]] || false
}

@test "swift: exits silently for xcodeproj dir missing project.pbxproj" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  bar_run swift "$FAKE_PROJ"
  local stripped; stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "swift: renders XCTest for Xcode project with unit-test target" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf 'productType = "com.apple.product-type.bundle.unit-test";\n' \
    > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"XCTest"* ]] || false
}

@test "swift: no XCTest for Xcode project without test targets" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf 'productType = "com.apple.product-type.application";\n' \
    > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"XCTest"* ]] || false
}

@test "swift: renders SwiftLint for Xcode project with .swiftlint.yml" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf 'PBXProject\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  printf 'disabled_rules: []\n' > "$FAKE_PROJ/.swiftlint.yml"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SwiftLint"* ]] || false
}

@test "swift: renders Xcode project from BOTTOMLINE_SIGNAL_DIR subdir" {
  mkdir -p "$FAKE_PROJ/ios/App.xcodeproj"
  printf 'productType = "com.apple.product-type.bundle.unit-test";\n' \
    > "$FAKE_PROJ/ios/App.xcodeproj/project.pbxproj"
  bar_run swift "$FAKE_PROJ" 0 "" "" "$FAKE_PROJ/ios"
  [[ "$BAR_OUTPUT" == *"Swift"* ]] || false
  [[ "$BAR_OUTPUT" == *"XCTest"* ]] || false
}

@test "swift: Xcode project shows compiler version with v prefix" {
  mkdir -p "$FAKE_PROJ/App.xcodeproj"
  printf 'PBXProject\n' > "$FAKE_PROJ/App.xcodeproj/project.pbxproj"
  local _bin; _bin=$(mktemp -d)
  printf '#!/bin/sh\necho "swift-driver version: 1.120 Apple Swift version 6.2.1 (swiftlang-6.2.1)"\n' > "$_bin/swift"
  chmod +x "$_bin/swift"
  PATH="$_bin:$PATH" bar_run swift "$FAKE_PROJ"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" == *"Swift v6.2.1"* ]] || false
}

@test "swift: SPM path preferred over Xcode path when Package.swift present" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf 'PBXProject\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  printf '// swift-tools-version: 5.9\n' > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"tools v5.9"* ]] || false
}

@test "swift: cache keys differ for two sibling packages in different subdirs" {
  mkdir -p "$FAKE_PROJ/CoreA" "$FAKE_PROJ/CoreB" "$FAKE_PROJ/.bl_cache"
  printf '// swift-tools-version: 5.9\n' > "$FAKE_PROJ/CoreA/Package.swift"
  printf '// swift-tools-version: 5.7\n' > "$FAKE_PROJ/CoreB/Package.swift"

  bar_run swift "$FAKE_PROJ" 60 "" "" "$FAKE_PROJ/CoreA"
  bar_run swift "$FAKE_PROJ" 60 "" "" "$FAKE_PROJ/CoreB"

  local count; count=$(find -L "$FAKE_PROJ/.bl_cache" -maxdepth 1 -name "bl_swift_*.txt" 2>/dev/null | wc -l | tr -d ' ')
  [ "$count" -ge 2 ]
}

# ── Slot 2: Package managers ──────────────────────────────────────────────────

@test "swift: renders SwiftPM for a Package.swift project" {
  printf '// swift-tools-version: 5.9\n' > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SwiftPM"* ]] || return 1
}

@test "swift: renders SwiftPM for Xcode project with remote package references" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf '/* Begin XCRemoteSwiftPackageReference section */\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SwiftPM"* ]] || return 1
}

@test "swift: no SwiftPM for Xcode project without package references" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf 'PBXProject\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"SwiftPM"* ]] || return 1
}

@test "swift: renders CocoaPods with version from Podfile.lock (Xcode project)" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf 'PBXProject\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  printf "platform :ios, '15.0'\n" > "$FAKE_PROJ/Podfile"
  printf 'PODS:\n  - Alamofire (5.8.1)\n\nCOCOAPODS: 1.15.2\n' > "$FAKE_PROJ/Podfile.lock"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"CocoaPods v1.15.2"* ]] || return 1
}

@test "swift: renders CocoaPods without version when only Podfile exists" {
  printf '// swift-tools-version: 5.9\n' > "$FAKE_PROJ/Package.swift"
  printf "platform :ios, '15.0'\n" > "$FAKE_PROJ/Podfile"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"CocoaPods"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"CocoaPods v"* ]] || return 1
}

@test "swift: renders Carthage when Cartfile exists" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf 'PBXProject\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  printf 'github "Alamofire/Alamofire" ~> 5.8\n' > "$FAKE_PROJ/Cartfile"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Carthage"* ]] || return 1
}

@test "swift: no CocoaPods or Carthage without their files" {
  printf '// swift-tools-version: 5.9\n' > "$FAKE_PROJ/Package.swift"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"CocoaPods"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"Carthage"* ]] || return 1
}

@test "swift: package managers sit between runtime and framework (SwiftPM, CocoaPods, Carthage)" {
  printf '// swift-tools-version: 5.9\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '{"pins":[{"identity":"vapor","state":{"version":"4.89.0"}}],"version":2}' > "$FAKE_PROJ/Package.resolved"
  printf "platform :ios, '15.0'\n" > "$FAKE_PROJ/Podfile"
  printf 'github "x/y"\n' > "$FAKE_PROJ/Cartfile"
  bar_run swift "$FAKE_PROJ"
  local tools_pos spm_pos pods_pos carth_pos vapor_pos
  tools_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'tools v5.9' | head -1 | cut -d: -f1)
  spm_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'SwiftPM' | head -1 | cut -d: -f1)
  pods_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'CocoaPods' | head -1 | cut -d: -f1)
  carth_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Carthage' | head -1 | cut -d: -f1)
  vapor_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Vapor' | head -1 | cut -d: -f1)
  [[ -n "$tools_pos" && -n "$spm_pos" && -n "$pods_pos" && -n "$carth_pos" && -n "$vapor_pos" ]] || return 1
  [[ "$tools_pos" -lt "$spm_pos" ]] || return 1
  [[ "$spm_pos" -lt "$pods_pos" ]] || return 1
  [[ "$pods_pos" -lt "$carth_pos" ]] || return 1
  [[ "$carth_pos" -lt "$vapor_pos" ]] || return 1
}

# ── Slot 5: Nimble and SnapshotTesting ────────────────────────────────────────

@test "swift: renders Nimble alongside Quick from Package.resolved" {
  printf 'import PackageDescription\nlet package = Package(name: "x", targets: [.testTarget(name: "xTests", dependencies: [])])\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '{"pins":[{"identity":"quick","location":"https://github.com/Quick/Quick"},{"identity":"nimble","location":"https://github.com/Quick/Nimble"}]}' \
    > "$FAKE_PROJ/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  local quick_pos nimble_pos
  quick_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Quick' | head -1 | cut -d: -f1)
  nimble_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Nimble' | head -1 | cut -d: -f1)
  [[ -n "$quick_pos" && -n "$nimble_pos" ]] || return 1
  [[ "$quick_pos" -lt "$nimble_pos" ]] || return 1
  [[ "$BAR_OUTPUT" != *"XCTest"* ]] || return 1
}

@test "swift: Nimble does not suppress XCTest" {
  printf 'import PackageDescription\nlet package = Package(name: "x", targets: [.testTarget(name: "xTests", dependencies: [])])\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '{"pins":[{"identity":"nimble","location":"https://github.com/Quick/Nimble"}]}' > "$FAKE_PROJ/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Nimble"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"XCTest"* ]] || return 1
}

@test "swift: renders SnapshotTesting from Package.resolved" {
  printf 'import PackageDescription\nlet package = Package(name: "x")\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '{"pins":[{"identity":"swift-snapshot-testing","location":"https://github.com/pointfreeco/swift-snapshot-testing"}]}' \
    > "$FAKE_PROJ/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SnapshotTesting"* ]] || return 1
}

@test "swift: no Nimble or SnapshotTesting when absent" {
  printf 'import PackageDescription\nlet package = Package(name: "x")\n' > "$FAKE_PROJ/Package.swift"
  printf '%s\n' '{"pins":[{"identity":"alamofire","location":"https://github.com/Alamofire/Alamofire"}]}' > "$FAKE_PROJ/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Nimble"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"SnapshotTesting"* ]] || return 1
}

@test "swift: Xcode project renders SnapshotTesting and Nimble from the project's Package.resolved" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj/project.xcworkspace/xcshareddata/swiftpm"
  printf 'productType = "com.apple.product-type.bundle.unit-test";\nXCRemoteSwiftPackageReference\n' \
    > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  printf '%s\n' '{"pins":[{"identity":"nimble"},{"identity":"swift-snapshot-testing"}],"version":2}' \
    > "$FAKE_PROJ/MyApp.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  local nimble_pos xctest_pos snap_pos
  nimble_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Nimble' | head -1 | cut -d: -f1)
  xctest_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'XCTest' | head -1 | cut -d: -f1)
  snap_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'SnapshotTesting' | head -1 | cut -d: -f1)
  [[ -n "$nimble_pos" && -n "$xctest_pos" && -n "$snap_pos" ]] || return 1
  [[ "$nimble_pos" -lt "$xctest_pos" ]] || return 1
  [[ "$xctest_pos" -lt "$snap_pos" ]] || return 1
}

@test "swift: Xcode project renders Nimble and SnapshotTesting from Podfile.lock" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf 'PBXProject\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  printf 'PODS:\n  - Nimble (13.2.0)\n  - SnapshotTesting (1.15.0)\n\nCOCOAPODS: 1.15.2\n' > "$FAKE_PROJ/Podfile.lock"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Nimble"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"SnapshotTesting"* ]] || return 1
}

# ── Xcode project: Quick and Swift Testing layering ──────────────────────────

@test "swift: Xcode project renders Quick and suppresses XCTest" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj/project.xcworkspace/xcshareddata/swiftpm"
  printf 'productType = "com.apple.product-type.bundle.unit-test";\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  printf '%s\n' '{"pins":[{"identity":"quick"},{"identity":"nimble"}],"version":2}' \
    > "$FAKE_PROJ/MyApp.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  local quick_pos nimble_pos
  quick_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Quick' | head -1 | cut -d: -f1)
  nimble_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Nimble' | head -1 | cut -d: -f1)
  [[ -n "$quick_pos" && -n "$nimble_pos" ]] || return 1
  [[ "$quick_pos" -lt "$nimble_pos" ]] || return 1
  [[ "$BAR_OUTPUT" != *"XCTest"* ]] || return 1
}

@test "swift: Xcode project renders Quick from Podfile.lock and suppresses XCTest" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj"
  printf 'productType = "com.apple.product-type.bundle.unit-test";\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  printf 'PODS:\n  - Quick (7.4.0)\n\nCOCOAPODS: 1.15.2\n' > "$FAKE_PROJ/Podfile.lock"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Quick"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"XCTest"* ]] || return 1
}

@test "swift: Xcode project renders Swift Testing from a workspace Package.resolved and suppresses XCTest" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj" "$FAKE_PROJ/MyApp.xcworkspace/xcshareddata/swiftpm"
  printf 'productType = "com.apple.product-type.bundle.unit-test";\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  printf '%s\n' '{"pins":[{"identity":"swift-testing"}],"version":2}' \
    > "$FAKE_PROJ/MyApp.xcworkspace/xcshareddata/swiftpm/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Swift Testing"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"XCTest"* ]] || return 1
}

@test "swift: Xcode project keeps XCTest when neither Quick nor Swift Testing is present" {
  mkdir -p "$FAKE_PROJ/MyApp.xcodeproj/project.xcworkspace/xcshareddata/swiftpm"
  printf 'productType = "com.apple.product-type.bundle.unit-test";\n' > "$FAKE_PROJ/MyApp.xcodeproj/project.pbxproj"
  printf '%s\n' '{"pins":[{"identity":"alamofire"}],"version":2}' \
    > "$FAKE_PROJ/MyApp.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
  bar_run swift "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"XCTest"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"Quick"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"Swift Testing"* ]] || return 1
}

# ── BOTTOMLINE_SIGNAL_DIR: config file beside a manifest in a subdirectory ───

@test "swift: renders SwiftLint from a config file in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/ios"
  printf 'import PackageDescription\nlet package = Package(name: "x")\n' > "$FAKE_PROJ/ios/Package.swift"
  printf 'disabled_rules: []\n' > "$FAKE_PROJ/ios/.swiftlint.yml"
  bar_run swift "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/ios"
  [[ "$BAR_OUTPUT" == *"SwiftLint"* ]] || false
}
