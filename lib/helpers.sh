#!/usr/bin/env bash
# Bar-side helpers — sources lib/ansi.sh, then layers cache helpers and
# BOTTOMLINE_* convenience vars on top.
# Source at the top of your bar (after the shebang and guard):
#   source "$BOTTOMLINE_LIB/helpers.sh"

# shellcheck source=lib/ansi.sh
source "$(dirname "${BASH_SOURCE[0]}")/ansi.sh"

# ── Cache helpers ─────────────────────────────────────────────────────────────

bl_cache_path() {
  local name="$1" ttl="${2:-5}" proj="$3"
  shift 3
  local bucket projhash fingerprint cache_dir
  cache_dir="${BOTTOMLINE_CACHE_DIR:-/tmp}"
  bucket=$(( $(date +%s) / (ttl * 60) ))
  projhash=$(printf '%s' "$proj" | (md5sum 2>/dev/null || md5) | cut -c1-8)
  fingerprint=$(bl_mtime_fingerprint "$@")
  printf '%s/bl_%s_%s_%s_%s.txt' "$cache_dir" "$name" "$projhash" "$fingerprint" "$bucket"
}

bl_cache_write() {
  local cache_file="$1" output="$2"
  if [[ -z "$output" ]]; then return; fi
  local stem; stem="${cache_file%_*_*.txt}"
  local cache_dir; cache_dir=$(dirname "$cache_file")
  if (set -C; printf '%s' "$output" > "$cache_file") 2>/dev/null; then
    find -L "$cache_dir" -maxdepth 1 -name "${stem##*/}_*_*.txt" \
      ! -name "$(basename "$cache_file")" -print0 2>/dev/null | xargs -0 rm -f 2>/dev/null
  fi
}

# A directory counts too: its mtime changes when an entry is added or removed.
bl_mtime_fingerprint() {
  local mtimes=''
  for f in "$@"; do
    if [[ -f "$f" || -d "$f" ]]; then
      mtimes+=$(stat -c '%Y' "$f" 2>/dev/null || stat -f '%m' "$f" 2>/dev/null || printf '0')
      mtimes+=$'\n'
    else
      mtimes+=$'0\n'
    fi
  done
  printf '%s' "$mtimes" | (md5sum 2>/dev/null || md5) | cut -c1-8
}

# ── Convenience variables from BOTTOMLINE_* env vars ─────────────────────────
# shellcheck disable=SC2034  # used by scripts that source this file
R="$BOTTOMLINE_RESET"
# shellcheck disable=SC2034
B="$BOTTOMLINE_BOLD"
# shellcheck disable=SC2034
N=$'\e[22m'
# shellcheck disable=SC2034
SEP="$BOTTOMLINE_SEP"
# shellcheck disable=SC2034  # used by scripts that source this file
FG_TEXT=$(make_fg   "$(hex_to_rgb "$BOTTOMLINE_TEXT_HEX")")
# shellcheck disable=SC2034
FG_ACCENT=$(make_fg "$(hex_to_rgb "$BOTTOMLINE_ACCENT_HEX")")
# shellcheck disable=SC2034
FG_WARN=$(make_fg   "$(hex_to_rgb "${BOTTOMLINE_WARN_HEX:-#f4a261}")")
# shellcheck disable=SC2034
FG_CRIT=$(make_fg   "$(hex_to_rgb "${BOTTOMLINE_DANGER_HEX:-#e05a4e}")")

# ── Bar boilerplate helpers ───────────────────────────────────────────────────

# bl_bar_init <name> <fallback_text_hex> <fallback_accent_hex> <fallback_gradient_json> [cache_input_file…]
# Collapses the cache-check + color-init prelude. Sets FG_TEXT, FG_ACCENT,
# _bar_gradient, _bl_ttl, _bl_cache. On cache hit: prints cached output and
# exit 0s the calling script. Reads $PROJ (must be set before calling).
# When BOTTOMLINE_SIGNAL_DIR differs from PROJ (subdir detection), it is
# appended to the project key so each subdir gets its own cache entry.
# shellcheck disable=SC2153  # PROJ is set by the calling bar script
bl_bar_init() {
  local name="$1" fb_text="$2" fb_accent="$3" fb_gradient="$4"
  shift 4
  _bl_ttl="${BOTTOMLINE_BAR_REFRESH_MINUTES:-5}"
  [[ "$_bl_ttl" =~ ^[0-9]+$ ]] || _bl_ttl=5
  if [[ "$_bl_ttl" -gt 0 ]]; then
    local _cache_proj="$PROJ"
    [[ -n "${BOTTOMLINE_SIGNAL_DIR:-}" && "${BOTTOMLINE_SIGNAL_DIR}" != "$PROJ" ]] && \
      _cache_proj="${PROJ}:${BOTTOMLINE_SIGNAL_DIR}"
    _bl_cache=$(bl_cache_path "$name" "$_bl_ttl" "$_cache_proj" "$@")
    if [[ -f "$_bl_cache" ]]; then
      cat "$_bl_cache"
      exit 0
    fi
  fi
  if [[ -z "${BOTTOMLINE_BAR_COLORS:-}" ]]; then
    FG_TEXT=$(make_fg "$(hex_to_rgb "$fb_text")")
    FG_ACCENT=$(make_fg "$(hex_to_rgb "$fb_accent")")
    _bar_gradient="$fb_gradient"
  else
    _bar_gradient="$BOTTOMLINE_GRADIENT"
  fi
}

# bl_bar_finish <gradient_json>
# Wraps the post-render tail. Returns 0 if _sc is empty (nothing to render).
# Otherwise captures flush output, caches it if _bl_ttl > 0, and prints it.
bl_bar_finish() {
  local gradient_json="$1"
  # shellcheck disable=SC2154  # _sc declared in lib/ansi.sh
  (( ${#_sc[@]} == 0 )) && return 0
  local out
  out=$(flush "$gradient_json")
  if [[ "$_bl_ttl" -gt 0 && -n "$out" ]]; then
    bl_cache_write "$_bl_cache" "$out"
  fi
  printf '%s' "$out"
}

# bl_icon_set <var_name> <nerd_bytes> <emoji> [fallback]
# Sets a single icon variable based on BOTTOMLINE_ICON_TYPE.
bl_icon_set() {
  local var="$1" nerd="$2" emoji="$3" fallback="${4:-}"
  [[ "$var" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || return 1
  case "${BOTTOMLINE_ICON_TYPE:-}" in
    nerd)  printf -v "$var" '%s' "$nerd"     ;;
    emoji) printf -v "$var" '%s' "$emoji"    ;;
    *)     printf -v "$var" '%s' "$fallback" ;;
  esac
}

# bl_config_file <name>...
# True when any named file exists beside the manifest ($SIGNAL_DIR, which
# differs from $PROJ when the manifest is in a subdirectory) or at the project
# root ($PROJ). Use it for tool config files (linters, formatters, runners).
bl_config_file() { bl_config_path "$@" > /dev/null; }

# bl_config_path <name>...
# Prints the path of the first named file found, $SIGNAL_DIR before $PROJ;
# returns 1 when none exists.
# shellcheck disable=SC2153  # SIGNAL_DIR and PROJ are set by the calling bar
bl_config_path() {
  local _bl_n _bl_d
  for _bl_d in "${SIGNAL_DIR:-$PROJ}" "$PROJ"; do
    [[ -n "$_bl_d" ]] || continue
    for _bl_n in "$@"; do
      [[ -f "$_bl_d/$_bl_n" ]] && { printf '%s' "$_bl_d/$_bl_n"; return 0; }
    done
  done
  return 1
}

# bl_seg <icon> <label> [version] [state]
# Universal segment helper. Icon always accent regardless of state.
# state="warn": label (or version if present) turns FG_WARN; appends ⚠.
# state="crit": label (or version if present) turns FG_CRIT; appends 🛑.
# Empty icon: no leading FG_ACCENT escape (icon-type=none behaviour).
# Label and version pass through bl_clean (lib/ansi.sh); the icon does not.
bl_seg() {
  local icon="$1" label version state="${4:-}"
  bl_clean_to label "$2"; bl_clean_to version "${3:-}"
  local lc="$FG_TEXT" vc="$FG_ACCENT" trail=""
  if [[ "$state" == "warn" ]]; then
    if [[ -z "$version" ]]; then lc="$FG_WARN"; else vc="$FG_WARN"; fi
    trail=" ${FG_WARN}⚠"
  elif [[ "$state" == "crit" ]]; then
    if [[ -z "$version" ]]; then lc="$FG_CRIT"; else vc="$FG_CRIT"; fi
    trail=" ${FG_CRIT}🛑"
  fi
  local seg
  if [[ -n "$icon" ]]; then
    seg="${FG_ACCENT}${icon} ${lc}${label}"
  else
    seg="${lc}${label}"
  fi
  [[ -n "$version" ]] && seg+=" ${N}${vc}v${version}"
  seg+="$trail"
  add_seg "$seg"
}

# bl_data_seg <icon> <primary> [qualifier] [state] [bullet] [suffix]
# Two-element data segment. Primary is FG_TEXT; qualifier is normal-weight FG_ACCENT.
# bullet="1": insert "·" separator (use when primary and qualifier are logically independent).
# suffix: icon appended after qualifier, colored by state (replaces ⚠/🛑 trail when non-empty).
# state/trail rules same as bl_seg. Primary and qualifier pass through bl_clean.
bl_data_seg() {
  local icon="$1" primary qualifier state="${4:-}" bullet="${5:-}" suffix="${6:-}"
  bl_clean_to primary "$2"; bl_clean_to qualifier "${3:-}"
  local pc="$FG_TEXT" qc="$FG_ACCENT" sc="$FG_ACCENT" trail=""
  if [[ "$state" == "warn" ]]; then
    if [[ -z "$qualifier" ]]; then pc="$FG_WARN"; else qc="$FG_WARN"; fi
    sc="$FG_WARN"
    [[ -z "$suffix" ]] && trail=" ${FG_WARN}⚠"
  elif [[ "$state" == "crit" ]]; then
    if [[ -z "$qualifier" ]]; then pc="$FG_CRIT"; else qc="$FG_CRIT"; fi
    sc="$FG_CRIT"
    [[ -z "$suffix" ]] && trail=" ${FG_CRIT}🛑"
  fi
  local seg
  if [[ -n "$icon" ]]; then
    seg="${FG_ACCENT}${icon} ${pc}${primary}"
  else
    seg="${pc}${primary}"
  fi
  if [[ -n "$qualifier" ]]; then
    [[ "$bullet" == "1" ]] && seg+=" ${N}${qc}·"
    seg+=" ${N}${qc}${qualifier}"
  fi
  seg+="$trail"
  [[ -n "$suffix" ]] && seg+=" ${sc}${suffix}"
  add_seg "$seg"
}

# bl_version_seg <icon> <label> [version]
# Alias kept for backward compatibility. Delegates to bl_seg with no state.
bl_version_seg() { bl_seg "$1" "$2" "${3:-}"; }

# bl_laravel_cli_version
# Prints the version of the Laravel CLI (the `laravel` binary that
# laravel.com/install.sh puts in ~/.laravel/bin) from `laravel --version`,
# whose output starts with "Laravel CLI". Returns 1 when no `laravel` is on
# PATH or it is another binary, such as the older Composer "Laravel Installer".
# Bars show it beside a Laravel framework segment (PHP, Go, Rust).
bl_laravel_cli_version() {
  command -v laravel > /dev/null 2>&1 || return 1
  local out
  out=$(laravel --version 2>/dev/null | head -1)
  [[ "$out" == "Laravel CLI"* ]] || return 1
  printf '%s' "$out" | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1
}

# bl_log <level> <script> <message>
# Appends a timestamped entry to the log file when BOTTOMLINE_LOG_LEVEL is set
# to a value at or above <level> in severity (error > warn > debug).
# No-op when BOTTOMLINE_LOG_LEVEL is "off" or unset.
bl_log() {
  local level="$1" script="$2" msg="$3"
  [[ "${BOTTOMLINE_LOG_LEVEL:-off}" == "off" ]] && return 0
  local lvl min
  case "$level"                   in error) lvl=3;; warn) lvl=2;; debug) lvl=1;; *) return 0;; esac
  case "${BOTTOMLINE_LOG_LEVEL}" in error) min=3;; warn) min=2;; debug) min=1;; *) return 0;; esac
  (( lvl < min )) && return 0
  local logfile="${BOTTOMLINE_CACHE_DIR:-/tmp}/bottomline.log"
  [[ ! -e "$logfile" ]] && (umask 177 && touch "$logfile" 2>/dev/null)
  printf '[%s] [%-5s] [%s] %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$level" "$script" "$msg" \
    >> "$logfile" 2>/dev/null
}
