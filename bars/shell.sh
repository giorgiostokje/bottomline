#!/usr/bin/env bash
# Bottomline bar: Shell / Bash ecosystem bar
# Only renders when .sh scripts exist at the project root.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

bl_bar_init shell "#c8e8b0" "#4eb144" '["#0b1a06","#18330e"]'

# Hard guard: exit silently when no shell scripts exist at the project root.
_has_sh=false
for _f in "$PROJ"/*.sh; do [[ -f "$_f" ]] && _has_sh=true && break; done
$_has_sh || exit 0
unset _f _has_sh

# ── Icons ─────────────────────────────────────────────────────────────────────
bl_icon_set IC_SHELL $'\xef\x84\xa0' '🐚'  # U+F120  nf-fa-terminal
bl_icon_set IC_SC    $'\xef\x80\x8c' '✓'   # U+F00C  nf-fa-check
bl_icon_set IC_TEST  $'\xef\x81\x80' '🧪'  # U+F040  nf-fa-pencil
bl_icon_set IC_MAKE  $'\xef\x82\x85' '⚙'   # U+F085  nf-fa-cogs

# ── Target shell ──────────────────────────────────────────────────────────────
# Read declared shell from .shellcheckrc if present; fall back to bash.
target_shell='bash'
if [[ -f "$PROJ/.shellcheckrc" ]]; then
  _sc_shell=$(awk -F= '/^shell[ \t]*=/{gsub(/[ \t]/,"",$2); print $2; exit}' \
    "$PROJ/.shellcheckrc" 2>/dev/null)
  [[ -n "$_sc_shell" ]] && target_shell="$_sc_shell"
  unset _sc_shell
fi

# ── Bash version ──────────────────────────────────────────────────────────────
# BASH_VERSION is always set; strip the build/release suffix.
bash_version="${BASH_VERSION%%(*}"

# ── ShellCheck ────────────────────────────────────────────────────────────────
sc_version=''
if command -v shellcheck > /dev/null 2>&1; then
  _sc_raw=$(shellcheck --version 2>/dev/null)
  _sc_exit=$?
  (( _sc_exit != 0 )) && bl_log debug shell "shellcheck --version exit=${_sc_exit}"
  sc_version=$(printf '%s' "$_sc_raw" | awk '/^version:/{print $2; exit}')
fi

# ── bats ──────────────────────────────────────────────────────────────────────
bats_version=''
if command -v bats > /dev/null 2>&1; then
  _bats_raw=$(bats --version 2>/dev/null)
  _bats_exit=$?
  (( _bats_exit != 0 )) && bl_log debug shell "bats --version exit=${_bats_exit}"
  bats_version=$(printf '%s' "$_bats_raw" | awk '{print $2; exit}')
fi
has_bats=false
[[ -n "$bats_version" ]] && has_bats=true
# Fallback: any .bats file in the project tree (max 3 levels deep)
if ! $has_bats; then
  if find "$PROJ" -maxdepth 3 -type f -name '*.bats' -print -quit 2>/dev/null | grep -q .; then
    has_bats=true
  fi
fi

# ── ShellSpec / bashunit / shUnit2 (slot 5, beside bats) ─────────────────────
# Config/file signals first; bashunit also by binary on PATH. No versions:
# none of these has a lockfile or manifest to read one from cheaply.
has_shellspec=false
if [[ -f "$PROJ/.shellspec" ]]; then
  has_shellspec=true
else
  for _f in "$PROJ"/spec/*_spec.sh; do [[ -f "$_f" ]] && has_shellspec=true && break; done
fi

has_bashunit=false
if [[ -f "$PROJ/lib/bashunit" ]] || command -v bashunit > /dev/null 2>&1; then
  has_bashunit=true
fi

has_shunit2=false
if find "$PROJ" -maxdepth 3 -type f -name shunit2 -print -quit 2>/dev/null | grep -q .; then
  has_shunit2=true
elif grep -qsE '^[[:space:]]*(\.|source)[[:space:]].*shunit2' \
       "$PROJ"/*.sh "$PROJ"/test/*.sh "$PROJ"/tests/*.sh 2>/dev/null; then
  has_shunit2=true
fi
unset _f

# ── shfmt (slot 6, static analysis: formatter) ───────────────────────────────
# Binary on PATH, or an .editorconfig that configures shell files.
has_shfmt=false
if command -v shfmt > /dev/null 2>&1; then
  has_shfmt=true
elif [[ -f "$PROJ/.editorconfig" ]] && \
     grep -qsE '^[[:space:]]*shell_variant[[:space:]]*=|^\[.*[.{,](sh|bash)[],}]' "$PROJ/.editorconfig"; then
  has_shfmt=true
fi

# ── make ──────────────────────────────────────────────────────────────────────
has_make=false
[[ -f "$PROJ/Makefile" ]] && has_make=true

# ── Segments (canonical slot order) ───────────────────────────────────────────

# Slot 1: Runtime
bl_version_seg "$IC_SHELL" "$target_shell" "$bash_version"

# Slot 5: Testing
$has_bats && bl_version_seg "$IC_TEST" bats "$bats_version"
$has_shellspec && bl_seg "$IC_TEST" ShellSpec
$has_bashunit  && bl_seg "$IC_TEST" bashunit
$has_shunit2   && bl_seg "$IC_TEST" shUnit2

# Slot 6: Tooling
[[ -n "$sc_version" ]] && bl_version_seg "$IC_SC" ShellCheck "$sc_version"
$has_shfmt && bl_seg "$IC_SC" shfmt
$has_make && bl_seg "$IC_MAKE" make

bl_bar_finish "$_bar_gradient"
