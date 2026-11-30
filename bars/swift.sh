#!/usr/bin/env bash
# Bottomline bar: Swift ecosystem bar
# Renders for SPM (Package.swift) or Xcode (*.xcodeproj) projects.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0
# BOTTOMLINE_SIGNAL_DIR is set by auto-bar subdir detection when Package.swift
# or *.xcodeproj lives in a subdirectory of the project root.  Fall back to PROJ for root-level
# projects so the bar works in both cases.
SIGNAL_DIR="${BOTTOMLINE_SIGNAL_DIR:-$PROJ}"

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

# ── Determine project mode ────────────────────────────────────────────────────
has_package_swift=false
[[ -f "$SIGNAL_DIR/Package.swift" ]] && has_package_swift=true

xcodeproj_pbxproj=''
if ! $has_package_swift; then
  for _d in "$SIGNAL_DIR"/*.xcodeproj; do
    [[ -f "$_d/project.pbxproj" ]] && xcodeproj_pbxproj="$_d/project.pbxproj" && break
  done
  [[ -z "$xcodeproj_pbxproj" ]] && exit 0
fi

if $has_package_swift; then
  bl_bar_init swift "#f5ddd8" "#f05138" '["#1c0a06","#331008"]' "$SIGNAL_DIR/Package.swift" "$SIGNAL_DIR/Package.resolved"
else
  bl_bar_init swift "#f5ddd8" "#f05138" '["#1c0a06","#331008"]' "$xcodeproj_pbxproj"
fi

bl_icon_set IC_SWIFT    $'\xee\x9d\x95' '🦅'
bl_icon_set IC_VAPOR    $'\xef\x83\x90' '💧'
bl_icon_set IC_WEB      $'\xef\x83\xac' '🌐'
bl_icon_set IC_NET      $'\xef\x82\xac' '📡'
bl_icon_set IC_ARCH     $'\xef\x83\xa2' '🧩'
bl_icon_set IC_FIREBASE $'\xef\x84\xb5' '🔥'
bl_icon_set IC_TEST     $'\xef\x81\x80' '🧪'
bl_icon_set IC_LINT     $'\xef\x80\x8c' '✓'
bl_icon_set IC_FMT      $'\xef\x80\xb1' '🖋'

if $has_package_swift; then
  # ── SPM project ───────────────────────────────────────────────────────────

  # Read Swift tools version from Package.swift first line
  # e.g. // swift-tools-version: 5.9
  tools_version=$(head -1 "$SIGNAL_DIR/Package.swift" | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?')

  # Detect Vapor from Package.resolved
  has_vapor=false vapor_version=''
  resolved="$SIGNAL_DIR/Package.resolved"
  if [[ -f "$resolved" ]]; then
    if jq -e '.pins | any(.[]; .identity == "vapor" or (.package // "") == "vapor")' \
         "$resolved" > /dev/null 2>&1; then
      has_vapor=true
      vapor_version=$(jq -r '
        .pins[] | select(.identity == "vapor" or (.package // "") == "vapor")
        | .state.version // ""
      ' "$resolved" 2>/dev/null)
    fi
  fi
  if ! $has_vapor && grep -qi 'vapor/vapor\|\.package.*vapor' "$SIGNAL_DIR/Package.swift" 2>/dev/null; then
    has_vapor=true
  fi

  has_hummingbird=false
  has_alamofire=false alamofire_version=''
  has_quick=false
  has_swift_testing=false
  if [[ -f "$resolved" ]]; then
    grep -q '"hummingbird"' "$resolved" 2>/dev/null && has_hummingbird=true
    grep -q '"alamofire"' "$resolved" 2>/dev/null && has_alamofire=true
    grep -q '"quick"' "$resolved" 2>/dev/null && has_quick=true
    grep -q '"swift-testing"' "$resolved" 2>/dev/null && has_swift_testing=true
  fi
  if $has_alamofire && [[ -f "$resolved" ]]; then
    alamofire_version=$(jq -r '
      .pins[] | select(.identity == "alamofire" or ((.package // "") | ascii_downcase) == "alamofire")
      | .state.version // ""
    ' "$resolved" 2>/dev/null)
  fi

  # XCTest: present when Package.swift declares a .testTarget AND Quick/SwiftTesting absent
  has_xctest=false
  grep -q '.testTarget' "$SIGNAL_DIR/Package.swift" 2>/dev/null && has_xctest=true
  $has_quick && has_xctest=false
  $has_swift_testing && has_xctest=false

  has_tca=false
  grep -qiE 'composable.architecture' "$SIGNAL_DIR/Package.swift" 2>/dev/null && has_tca=true

  has_firebase=false
  grep -qi 'firebase' "$SIGNAL_DIR/Package.swift" 2>/dev/null && has_firebase=true

  # Slot 1: Runtime
  swift_seg="${FG_ACCENT}${IC_SWIFT} ${FG_TEXT}Swift"
  [[ -n "$tools_version" ]] && swift_seg+=" ${N}${FG_ACCENT}tools v${tools_version}"
  add_seg "$swift_seg"

  # Slot 3: Framework
  $has_vapor       && bl_version_seg "$IC_VAPOR" Vapor "$vapor_version"
  $has_hummingbird && bl_seg "$IC_WEB" Hummingbird

  # Slot 4: Add-ons
  $has_alamofire && bl_version_seg "$IC_NET" Alamofire "$alamofire_version"
  $has_tca       && bl_seg "$IC_ARCH" TCA
  $has_firebase  && bl_seg "$IC_FIREBASE" Firebase

  # Slot 5: Testing
  $has_quick         && bl_seg "$IC_TEST" Quick
  $has_swift_testing && bl_seg "$IC_TEST" "Swift Testing"
  $has_xctest        && bl_seg "$IC_TEST" XCTest

else
  # ── Xcode project (no Package.swift) ─────────────────────────────────────

  # Slot 1: Runtime — detect version from the Swift compiler
  swift_version=$(swift --version 2>&1 | grep -oE 'Swift version [0-9]+\.[0-9]+(\.[0-9]+)?' | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?')
  bl_seg "$IC_SWIFT" Swift "$swift_version"

  # Slot 5: Testing — XCTest when a unit-test or UI-test target is declared
  grep -qE 'unit-test|ui-testing' "$xcodeproj_pbxproj" 2>/dev/null && bl_seg "$IC_TEST" XCTest
fi

# ── Slot 6: Tooling (both SPM and Xcode paths) ───────────────────────────────
has_swiftlint=false
if [[ -f "$PROJ/.swiftlint.yml" || -f "$PROJ/.swiftlint.yaml" ]]; then
  has_swiftlint=true
elif command -v swiftlint > /dev/null 2>&1; then
  has_swiftlint=true
fi

has_swiftformat=false
if [[ -f "$PROJ/.swiftformat" ]]; then
  has_swiftformat=true
elif command -v swiftformat > /dev/null 2>&1; then
  has_swiftformat=true
fi

$has_swiftlint   && bl_seg "$IC_LINT" SwiftLint
$has_swiftformat && bl_seg "$IC_FMT" SwiftFormat

bl_bar_finish "$_bar_gradient"
