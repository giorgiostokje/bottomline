#!/usr/bin/env bash
# Bottomline bar: Dart / Flutter ecosystem bar
# Only renders when the project contains a pubspec.yaml.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0
SIGNAL_DIR="${BOTTOMLINE_SIGNAL_DIR:-$PROJ}"

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

bl_bar_init dart "#c5e8ff" "#0175C2" '["#042B59","#011F3F"]' \
  "$SIGNAL_DIR/pubspec.yaml" "$SIGNAL_DIR/pubspec.lock" \
  "$SIGNAL_DIR/.fvmrc" "$SIGNAL_DIR/.fvm/fvm_config.json" "$SIGNAL_DIR/melos.yaml" "$PROJ/melos.yaml"

[[ ! -f "$SIGNAL_DIR/pubspec.yaml" ]] && exit 0

# Returns the locked version of a dep from pubspec.lock, or constraint from pubspec.yaml.
# POSIX awk only (2-arg match + RSTART/RLENGTH): macOS ships BSD awk, not gawk.
pubspec_dep_version() {
  local pkg="$1"
  if [[ -f "$SIGNAL_DIR/pubspec.lock" ]]; then
    awk -v p="$pkg" '
      /^  [a-z_]/ { cur=substr($1,1,length($1)-1) }
      cur==p && /version:/ { if (match($0,/[0-9]+\.[0-9]+(\.[0-9]+)?/)) print substr($0,RSTART,RLENGTH); exit }
    ' "$SIGNAL_DIR/pubspec.lock" 2>/dev/null
    return
  fi
  awk -v p="$pkg" '
    $0 ~ "^[[:space:]]+"p":" { if (match($0,/[0-9]+\.[0-9]+(\.[0-9]+)?/)) print substr($0,RSTART,RLENGTH); exit }
  ' "$SIGNAL_DIR/pubspec.yaml" 2>/dev/null
}

bl_icon_set IC_DART     $'\xef\x88\x99' '🎯'  # U+F219  nf-fa-diamond
bl_icon_set IC_FLUTTER   $'\xef\x84\x8b' '🐦' # U+F10B  nf-fa-mobile
bl_icon_set IC_TEST     $'\xef\x81\x80' '🧪'  # U+F040  nf-fa-pencil
bl_icon_set IC_STATE    $'\xef\x84\xa9' '🧭'  # U+F129  nf-fa-info (state mgmt)
bl_icon_set IC_NET      $'\xef\x82\xac' '🌐'  # U+F0AC  nf-fa-globe (HTTP)
bl_icon_set IC_LINT     $'\xef\x80\x8c' '✓'   # U+F00C  nf-fa-check
bl_icon_set IC_ROUTER   $'\xef\x83\xac' '🗺'  # U+F0EC  nf-fa-exchange (routing)
bl_icon_set IC_DI       $'\xef\x87\xa6' '💉'  # U+F1E6  nf-fa-plug (DI)
bl_icon_set IC_CODEGEN  $'\xef\x84\xa1' '❄'   # U+F121  nf-fa-code (code-gen)
bl_icon_set IC_DB       $'\xef\x87\x80' '🗄'   # U+F1C0  nf-fa-database
bl_icon_set IC_PKG      $'\xef\x86\xb3' '📦'  # U+F1B3  nf-fa-cubes (monorepo / packages)

# ── Parse pubspec.yaml ────────────────────────────────────────────────────────
pkg_name=$(grep -m1 '^name:' "$SIGNAL_DIR/pubspec.yaml" 2>/dev/null | awk '{print $2}')

sdk_version=$(grep -A5 '^environment:' "$SIGNAL_DIR/pubspec.yaml" 2>/dev/null \
  | grep -m1 'sdk:' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)

is_flutter=false
grep -q 'sdk:\s*flutter' "$SIGNAL_DIR/pubspec.yaml" 2>/dev/null && is_flutter=true

# ── Flutter SDK pinned by FVM (.fvmrc, or legacy .fvm/fvm_config.json) ───────
fvm_flutter=''
if [[ -f "$SIGNAL_DIR/.fvmrc" ]]; then
  fvm_flutter=$(jq -r '.flutter // empty' "$SIGNAL_DIR/.fvmrc" 2>/dev/null)
fi
if [[ -z "$fvm_flutter" && -f "$SIGNAL_DIR/.fvm/fvm_config.json" ]]; then
  fvm_flutter=$(jq -r '.flutterSdkVersion // empty' "$SIGNAL_DIR/.fvm/fvm_config.json" 2>/dev/null)
fi
# An FVM pin means a Flutter project even when pubspec.yaml does not say so.
[[ -n "$fvm_flutter" ]] && is_flutter=true

# ── Melos (monorepo tool): melos.yaml, a melos dep, or a top-level melos: key ─
has_melos=false
melos_version=''
if bl_config_file melos.yaml \
  || grep -Eq '^([[:space:]]+)?melos:' "$SIGNAL_DIR/pubspec.yaml" 2>/dev/null; then
  has_melos=true
fi
$has_melos && melos_version=$(pubspec_dep_version "melos")

# ── Detect testing + add-ons + lints from pubspec.yaml ────────────────────────
pubspec="$SIGNAL_DIR/pubspec.yaml"

has_test=false
has_flutter_test=false
grep -Eq '^[[:space:]]+test:' "$pubspec" 2>/dev/null && has_test=true
grep -Eq '^[[:space:]]+flutter_test:' "$pubspec" 2>/dev/null && has_flutter_test=true
# Layering: flutter_test suppresses test
$has_flutter_test && has_test=false

state_mgmt=''
state_mgmt_display=''
state_mgmt_version=''
for sm in flutter_riverpod riverpod flutter_bloc bloc provider; do
  if grep -Eq "^[[:space:]]+${sm}:" "$pubspec" 2>/dev/null; then
    case "$sm" in
      flutter_riverpod|riverpod) state_mgmt='riverpod';  state_mgmt_display='Riverpod' ;;
      flutter_bloc|bloc)         state_mgmt='bloc';      state_mgmt_display='BLoC'     ;;
      provider)                  state_mgmt='provider';  state_mgmt_display='Provider' ;;
    esac
    break
  fi
done

if [[ -n "$state_mgmt" ]]; then
  case "$state_mgmt" in
    riverpod) state_mgmt_version=$(pubspec_dep_version "flutter_riverpod")
              [[ -z "$state_mgmt_version" ]] && state_mgmt_version=$(pubspec_dep_version "riverpod") ;;
    bloc)     state_mgmt_version=$(pubspec_dep_version "flutter_bloc")
              [[ -z "$state_mgmt_version" ]] && state_mgmt_version=$(pubspec_dep_version "bloc") ;;
    provider) state_mgmt_version=$(pubspec_dep_version "provider") ;;
  esac
fi

has_dio=false
dio_version=''
grep -Eq '^[[:space:]]+dio:' "$pubspec" 2>/dev/null && has_dio=true
$has_dio && dio_version=$(pubspec_dep_version "dio")

has_go_router=false
go_router_version=''
grep -Eq '^[[:space:]]+go_router:' "$pubspec" 2>/dev/null && has_go_router=true
$has_go_router && go_router_version=$(pubspec_dep_version "go_router")

has_get_it=false
get_it_version=''
grep -Eq '^[[:space:]]+get_it:' "$pubspec" 2>/dev/null && has_get_it=true
$has_get_it && get_it_version=$(pubspec_dep_version "get_it")

has_mocktail=false
grep -Eq '^[[:space:]]+mocktail:' "$pubspec" 2>/dev/null && has_mocktail=true

has_freezed=false
freezed_version=''
grep -Eq '^[[:space:]]+(freezed_annotation|freezed):' "$pubspec" 2>/dev/null && has_freezed=true
if $has_freezed; then
  freezed_version=$(pubspec_dep_version "freezed_annotation")
  [[ -z "$freezed_version" ]] && freezed_version=$(pubspec_dep_version "freezed")
fi

has_drift=false
drift_version=''
grep -Eq '^[[:space:]]+drift:' "$pubspec" 2>/dev/null && has_drift=true
$has_drift && drift_version=$(pubspec_dep_version "drift")

lint_pkg=''
lint_pkg_version=''
if grep -Eq '^[[:space:]]+very_good_analysis:' "$pubspec" 2>/dev/null; then
  lint_pkg='very_good_analysis'
elif grep -Eq '^[[:space:]]+flutter_lints:' "$pubspec" 2>/dev/null; then
  lint_pkg='flutter_lints'
elif grep -Eq '^[[:space:]]+lints:' "$pubspec" 2>/dev/null; then
  lint_pkg='lints'
fi
[[ -n "$lint_pkg" ]] && lint_pkg_version=$(pubspec_dep_version "$lint_pkg")

# ── Segments ──────────────────────────────────────────────────────────────────
bl_clean_to sdk_version "$sdk_version"
bl_clean_to pkg_name "$pkg_name"
dart_seg="${FG_ACCENT}${IC_DART} ${FG_TEXT}Dart"
[[ -n "$sdk_version" ]] && dart_seg+=" ${N}${FG_ACCENT}>=${sdk_version}"
[[ -n "$pkg_name" ]]    && dart_seg+=" ${FG_TEXT}${pkg_name}"
add_seg "$dart_seg"

# Slot 2: Package manager / monorepo tooling
$has_melos && bl_version_seg "$IC_PKG" Melos "$melos_version"

# Slot 3: Framework (with the FVM-pinned SDK: a version, or a channel such as stable)
if $is_flutter; then
  if [[ "$fvm_flutter" =~ ^[0-9] ]]; then
    bl_seg "$IC_FLUTTER" Flutter "$fvm_flutter"
  else
    bl_data_seg "$IC_FLUTTER" Flutter "$fvm_flutter"
  fi
fi

# Slot 4: Add-ons
[[ -n "$state_mgmt" ]] && bl_version_seg "$IC_STATE" "$state_mgmt_display" "$state_mgmt_version"
$has_dio && bl_version_seg "$IC_NET" Dio "$dio_version"
$has_go_router && bl_version_seg "$IC_ROUTER" go_router "$go_router_version"
$has_get_it && bl_version_seg "$IC_DI" get_it "$get_it_version"

# Slot 5: Testing
$has_flutter_test && bl_seg "$IC_TEST" flutter_test
$has_test         && bl_seg "$IC_TEST" test
$has_mocktail     && bl_seg "$IC_TEST" Mocktail

# Slot 6: Tooling
# static analysis
[[ -n "$lint_pkg" ]] && bl_version_seg "$IC_LINT" "$lint_pkg" "$lint_pkg_version"
# code-gen (compile-time code generation before ORM, per Flutter community convention)
$has_freezed && bl_version_seg "$IC_CODEGEN" Freezed "$freezed_version"
# ORM
$has_drift && bl_version_seg "$IC_DB" Drift "$drift_version"

bl_bar_finish "$_bar_gradient"
