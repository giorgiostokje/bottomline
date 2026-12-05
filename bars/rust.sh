#!/usr/bin/env bash
# Bottomline bar: Rust ecosystem bar
# Only renders when the project contains a Cargo.toml.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0
SIGNAL_DIR="${BOTTOMLINE_SIGNAL_DIR:-$PROJ}"

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

bl_bar_init rust "#f0ddd8" "#d05a38" '["#1a0a04","#301508"]' "$SIGNAL_DIR/Cargo.toml" "$SIGNAL_DIR/Cargo.lock" \
  "$SIGNAL_DIR/rust-toolchain.toml" "$SIGNAL_DIR/rust-toolchain" "$PROJ/rust-toolchain.toml" "$PROJ/rust-toolchain"

[[ ! -f "$SIGNAL_DIR/Cargo.toml" ]] && exit 0

# Returns the exact version of a package from Cargo.lock.
cargo_lock_version() {
  local pkg="$1"
  [[ ! -f "$SIGNAL_DIR/Cargo.lock" ]] && return
  awk -v p="$pkg" '
    /^\[\[package\]\]/ { name=""; ver="" }
    /^name = / { gsub(/"/, ""); sub(/^name = /, ""); name=$0 }
    /^version = / { gsub(/"/, ""); sub(/^version = /, ""); ver=$0 }
    name==p && ver!="" { print ver; exit }
  ' "$SIGNAL_DIR/Cargo.lock" 2>/dev/null
}

bl_icon_set IC_RUST      $'\xee\x9a\x8b' '🦀'  # U+E68B  nf-seti-rust
bl_icon_set IC_WORKSPACE $'\xef\x81\xae' '🗂'  # U+F06E  nf-fa-eye
bl_icon_set IC_WEB       $'\xef\x83\xac' '🌐'  # U+F0EC  nf-fa-exchange (web framework)
bl_icon_set IC_TEST      $'\xef\x81\x80' '🧪'  # U+F040  nf-fa-pencil (test runner)
bl_icon_set IC_RUNTIME   $'\xef\x83\xa4' '⚡'  # U+F0E4  nf-fa-tachometer (async runtime)
bl_icon_set IC_DB        $'\xef\x87\x80' '🗄'  # U+F1C0  nf-fa-database (ORM)
bl_icon_set IC_LINT      $'\xef\x80\x8c' '✓'   # U+F00C  nf-fa-check (linter)
bl_icon_set IC_CLI       $'\xef\x84\xa1' '⌨'    # U+F121  nf-fa-terminal (CLI framework)
bl_icon_set IC_PROTO     $'\xef\x80\xa2' '📡'   # U+F022  nf-fa-broadcast (gRPC)
bl_icon_set IC_DESKTOP   $'\xef\x84\x88' '🖥'   # U+F108  nf-fa-desktop (desktop app framework)
bl_icon_set IC_GAME      $'\xef\x84\xa2' '🎮'   # same glyph as the Lua bar's IC_GAME (game engine)
bl_icon_set IC_LARAVEL   $'\xee\x9c\xbf' '🔥'   # U+E73F  nf-dev-laravel (same as the PHP bar)
bl_icon_set IC_LARAVEL_CLI $'\xef\x84\xa0' '💻'  # U+F120  nf-fa-terminal

# True when Cargo.toml declares the crate as a dependency: `name = ...` or
# `name.workspace = true` inside a dependency table ([dependencies],
# [dev-dependencies], [build-dependencies], [target.*.dependencies],
# [workspace.dependencies]), or a [dependencies.name] table of its own.
# A key in any other table ([features], [package], …) does not count.
cargo_has_dep() {
  awk -v d="$1" '
    BEGIN {
      tbl = "^\\[((workspace|target\\..+)\\.)?((dev|build)-)?dependencies"
      key = "^[[:space:]]*\"?" d "\"?[[:space:]]*(=|\\.)"
    }
    /^[[:space:]]*\[/ {
      h = $0; sub(/[[:space:]]*(#.*)?$/, "", h); sub(/^[[:space:]]+/, "", h)
      if (h ~ (tbl "\\." d "\\]$")) { found = 1; exit }
      indeps = (h ~ (tbl "\\]$")); next
    }
    indeps && $0 ~ key { found = 1; exit }
    END { exit !found }
  ' "$SIGNAL_DIR/Cargo.toml" 2>/dev/null
}


# ── Read Cargo.toml ───────────────────────────────────────────────────────────
edition=$(awk -F'"' '/^edition[[:space:]]*=/{print $2; exit}' "$SIGNAL_DIR/Cargo.toml" 2>/dev/null)
is_workspace=false
grep -q '^\[workspace\]' "$SIGNAL_DIR/Cargo.toml" && is_workspace=true

# ── Toolchain channel (rust-toolchain.toml, or the legacy rust-toolchain file) ──
toolchain=''
for _tc in "$SIGNAL_DIR/rust-toolchain.toml" "$SIGNAL_DIR/rust-toolchain" \
           "$PROJ/rust-toolchain.toml" "$PROJ/rust-toolchain"; do
  [[ -f "$_tc" ]] || continue
  if [[ "$_tc" == *.toml ]] || grep -q '^[[:space:]]*\[toolchain\]' "$_tc" 2>/dev/null; then
    # TOML: read channel = "x" or channel = 'x'; no channel key → no channel.
    toolchain=$(awk -v q="'" '/^[[:space:]]*channel[[:space:]]*=/ {
      v=$0; sub(/^[^=]*=[[:space:]]*/, "", v)
      if (v ~ /^"/) { sub(/^"/, "", v); sub(/".*$/, "", v) }
      else if (substr(v, 1, 1) == q) { v = substr(v, 2); sub(q ".*$", "", v) }
      else v = ""
      print v; exit
    }' "$_tc" 2>/dev/null)
  else
    # Legacy format: the file holds only the channel name.
    toolchain=$(awk 'NF{gsub(/[[:space:]]/, ""); print; exit}' "$_tc" 2>/dev/null)
  fi
  break
done
toolchain_display="$toolchain"
[[ "$toolchain" =~ ^[0-9]+\.[0-9]+ ]] && toolchain_display="v${toolchain}"


# ── Detect frameworks/libraries from Cargo.toml ───────────────────────────────
framework=''
framework_display=''
framework_version=''
# Laravel Rust comes first: it is built on axum, so it suppresses axum.
for fw in laravel-rust actix-web axum rocket warp; do
  if cargo_has_dep "$fw"; then
    case "$fw" in
      laravel-rust) framework_display='Laravel Rust' ;;
      actix-web) framework_display='Actix Web' ;;
      axum)      framework_display='axum'      ;;
      rocket)    framework_display='Rocket'    ;;
      warp)      framework_display='warp'      ;;
    esac
    framework="$fw"
    framework_version=$(cargo_lock_version "$fw")
    break
  fi
done

# App / UI frameworks: shown beside a web framework (Leptos and Dioxus run on axum).
app_frameworks=()   # entries: "icon|label|version"
for _crate in leptos dioxus tauri bevy; do
  cargo_has_dep "$_crate" || continue
  case "$_crate" in
    leptos) _ic="$IC_WEB"     _label='Leptos' ;;
    dioxus) _ic="$IC_WEB"     _label='Dioxus' ;;
    tauri)  _ic="$IC_DESKTOP" _label='Tauri'  ;;
    bevy)   _ic="$IC_GAME"    _label='Bevy'   ;;
  esac
  app_frameworks+=("${_ic}|${_label}|$(cargo_lock_version "$_crate")")
done

# Testing libraries (slot 5), after the nextest runner.
test_libs=()   # entries: "label|version"
for _crate in insta proptest mockall criterion; do
  cargo_has_dep "$_crate" || continue
  case "$_crate" in
    insta)     _label='insta'     ;;
    proptest)  _label='proptest'  ;;
    mockall)   _label='mockall'   ;;
    criterion) _label='Criterion' ;;
  esac
  test_libs+=("${_label}|$(cargo_lock_version "$_crate")")
done

has_tokio=false
tokio_version=''
cargo_has_dep tokio && has_tokio=true
$has_tokio && tokio_version=$(cargo_lock_version "tokio")

has_tonic=false
tonic_version=''
cargo_has_dep tonic && has_tonic=true
$has_tonic && tonic_version=$(cargo_lock_version "tonic")

has_clap=false
clap_version=''
cargo_has_dep clap && has_clap=true
$has_clap && clap_version=$(cargo_lock_version "clap")

has_sqlx=false
sqlx_version=''
cargo_has_dep sqlx && has_sqlx=true
$has_sqlx && sqlx_version=$(cargo_lock_version "sqlx")

has_diesel=false
diesel_version=''
cargo_has_dep diesel && has_diesel=true
$has_diesel && diesel_version=$(cargo_lock_version "diesel")

has_seaorm=false
seaorm_version=''
cargo_has_dep sea-orm && has_seaorm=true
$has_seaorm && seaorm_version=$(cargo_lock_version "sea-orm")

# nextest: lockfile dep OR config OR binary
has_nextest=false
nextest_version=''
if [[ -f "$SIGNAL_DIR/Cargo.lock" ]] && grep -q '"cargo-nextest"' "$SIGNAL_DIR/Cargo.lock" 2>/dev/null; then
  has_nextest=true
elif bl_config_file .config/nextest.toml; then
  has_nextest=true
elif command -v cargo-nextest > /dev/null 2>&1; then
  has_nextest=true
fi
$has_nextest && nextest_version=$(cargo_lock_version "cargo-nextest")

# clippy: rust-toolchain.toml component OR binary
has_clippy=false
if _rt_toml=$(bl_config_path rust-toolchain.toml) && grep -q 'clippy' "$_rt_toml" 2>/dev/null; then
  has_clippy=true
elif command -v cargo-clippy > /dev/null 2>&1; then
  has_clippy=true
fi

# ── Segments (canonical slot order) ───────────────────────────────────────────
# Slot 1: Runtime
bl_clean_to toolchain_display "$toolchain_display"
bl_clean_to edition "$edition"
rust_seg="${FG_ACCENT}${IC_RUST} ${FG_TEXT}Rust"
[[ -n "$toolchain" ]] && rust_seg+=" ${N}${FG_ACCENT}${toolchain_display}"
[[ -n "$toolchain" && -n "$edition" ]] && rust_seg+=" ${N}${FG_ACCENT}·"
[[ -n "$edition" ]] && rust_seg+=" ${FG_ACCENT}${edition}"
$is_workspace && rust_seg+=" ${FG_ACCENT}${IC_WORKSPACE}${FG_TEXT} workspace"
add_seg "$rust_seg"

# Slot 3: Framework
_fw_ic="$IC_WEB"
[[ "$framework" == laravel-rust ]] && _fw_ic="$IC_LARAVEL"
[[ -n "$framework" ]] && bl_version_seg "$_fw_ic" "$framework_display" "$framework_version"
if [[ "$framework" == laravel-rust ]] && laravel_cli_version=$(bl_laravel_cli_version); then
  bl_seg "$IC_LARAVEL_CLI" "Laravel CLI" "$laravel_cli_version"
fi
for _fw in "${app_frameworks[@]}"; do
  IFS='|' read -r _ic _label _ver <<< "$_fw"
  bl_version_seg "$_ic" "$_label" "$_ver"
done
$has_clap && bl_version_seg "$IC_CLI" Clap "$clap_version"

# Slot 4: Add-ons
$has_tokio && bl_version_seg "$IC_RUNTIME" Tokio "$tokio_version"
$has_tonic && bl_version_seg "$IC_PROTO" Tonic "$tonic_version"

# Slot 5: Testing
$has_nextest && bl_version_seg "$IC_TEST" nextest "$nextest_version"
for _tl in "${test_libs[@]}"; do
  IFS='|' read -r _label _ver <<< "$_tl"
  bl_version_seg "$IC_TEST" "$_label" "$_ver"
done

# Slot 6: Tooling
$has_clippy && bl_version_seg "$IC_LINT" Clippy ""
$has_sqlx && bl_version_seg "$IC_DB" sqlx "$sqlx_version"
$has_diesel && bl_version_seg "$IC_DB" diesel "$diesel_version"
$has_seaorm && bl_version_seg "$IC_DB" SeaORM "$seaorm_version"

bl_bar_finish "$_bar_gradient"
