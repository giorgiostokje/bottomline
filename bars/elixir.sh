#!/usr/bin/env bash
# Bottomline bar: Elixir ecosystem bar
# Only renders when the project contains a mix.exs.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0
SIGNAL_DIR="${BOTTOMLINE_SIGNAL_DIR:-$PROJ}"

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

bl_bar_init elixir "#e8d8f8" "#a078d8" '["#180c2e","#2a1850"]' "$SIGNAL_DIR/mix.exs" "$SIGNAL_DIR/mix.lock" \
  "$SIGNAL_DIR/.tool-versions" "$SIGNAL_DIR/mise.toml" "$SIGNAL_DIR/.mise.toml"

[[ ! -f "$SIGNAL_DIR/mix.exs" ]] && exit 0

bl_icon_set IC_ELIXIR   $'\xef\x81\xad' '💧'
bl_icon_set IC_PHOENIX  $'\xef\x86\x85' '🔥'
bl_icon_set IC_ASH      $'\xef\x81\xac' '🌋'
bl_icon_set IC_LV       $'\xef\x84\xa1' '🔌'
bl_icon_set IC_GRAPHQL  $'\xef\x83\xac' '◈'
bl_icon_set IC_QUEUE    $'\xef\x83\xa2' '📨'
bl_icon_set IC_HTTP     $'\xef\x82\xac' '🌐'
bl_icon_set IC_DB       $'\xef\x87\x80' '🗄'
bl_icon_set IC_TEST     $'\xef\x81\x80' '🧪'
bl_icon_set IC_LINT     $'\xef\x80\x8c' '✓'
bl_icon_set IC_TYPE     $'\xef\x80\xae' '🔎'
bl_icon_set IC_ERLANG   $'\xee\x9e\xb1' '☎'   # U+E7B1  nf-dev-erlang
bl_icon_set IC_NERVES   $'\xef\x8b\x9b' '📟'  # U+F2DB  nf-fa-microchip


# ── Read Elixir version constraint from mix.exs ───────────────────────────────
elixir_version=$(grep -m1 'elixir:' "$SIGNAL_DIR/mix.exs" 2>/dev/null \
  | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?')

# Fallback: .tool-versions (asdf/mise) or .elixir-version
if [[ -z "$elixir_version" && -f "$SIGNAL_DIR/.tool-versions" ]]; then
  elixir_version=$(awk '/^elixir /{print $2; exit}' "$SIGNAL_DIR/.tool-versions" 2>/dev/null)
fi
[[ -z "$elixir_version" && -f "$SIGNAL_DIR/.elixir-version" ]] && \
  elixir_version=$(tr -d '[:space:]' < "$SIGNAL_DIR/.elixir-version")

# ── Erlang/OTP version from .tool-versions or mise.toml ───────────────────────
otp_version=''
if [[ -f "$SIGNAL_DIR/.tool-versions" ]]; then
  otp_version=$(awk '/^erlang[[:space:]]/{print $2; exit}' "$SIGNAL_DIR/.tool-versions" 2>/dev/null)
  # Only real versions (skip "system", "ref:...", "latest").
  [[ "$otp_version" =~ ^[0-9] ]] || otp_version=''
fi
if [[ -z "$otp_version" ]]; then
  for _mise in "$SIGNAL_DIR/mise.toml" "$SIGNAL_DIR/.mise.toml"; do
    [[ -f "$_mise" ]] || continue
    # Reads erlang = "27.1" (or ["27.1"] / { version = "27.1" }) inside [tools].
    otp_version=$(awk '
      /^[[:space:]]*\[/ { in_tools = ($0 ~ /^[[:space:]]*\[tools\][[:space:]]*$/); next }
      in_tools && /^[[:space:]]*"?erlang"?[[:space:]]*=/ {
        if (match($0, /[0-9]+(\.[0-9]+)*/)) { print substr($0, RSTART, RLENGTH); exit }
      }' "$_mise" 2>/dev/null)
    [[ -n "$otp_version" ]] && break
  done
fi
# ── Detect Phoenix from mix.lock ──────────────────────────────────────────────
has_phoenix=false phoenix_version=''
lock="$SIGNAL_DIR/mix.lock"
if [[ -f "$lock" ]]; then
  if grep -q '"phoenix"' "$lock" 2>/dev/null; then
    has_phoenix=true
    phoenix_version=$(awk '/"phoenix"/{match($0,/"[0-9]+\.[0-9]+\.[0-9]+"/, a); if(a[0]) {gsub(/"/, "", a[0]); print a[0]; exit}}' "$lock" 2>/dev/null)
  fi
fi

# Fallback: check mix.exs deps for {:phoenix, ...}
if ! $has_phoenix && grep -q ':phoenix,' "$SIGNAL_DIR/mix.exs" 2>/dev/null; then
  has_phoenix=true
fi

# ── Detect add-ons + tooling from mix.lock ────────────────────────────────────
liveview_version=''
ecto_version=''
oban_version=''
ash_version=''
absinthe_version=''
broadway_version=''
req_version=''
credo_version=''
dialyxir_version=''
nerves_version=''
sobelow_version=''
styler_version=''

if [[ -f "$lock" ]]; then
  liveview_version=$(awk -F'"' '/"phoenix_live_view":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  ecto_version=$(awk -F'"' '/"ecto_sql":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  oban_version=$(awk -F'"' '/"oban":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  ash_version=$(awk -F'"' '/"ash":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  absinthe_version=$(awk -F'"' '/"absinthe":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  broadway_version=$(awk -F'"' '/"broadway":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  req_version=$(awk -F'"' '/"req":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  credo_version=$(awk -F'"' '/"credo":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  dialyxir_version=$(awk -F'"' '/"dialyxir":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  nerves_version=$(awk -F'"' '/"nerves":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  sobelow_version=$(awk -F'"' '/"sobelow":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
  styler_version=$(awk -F'"' '/"styler":/{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+\./){print $i; exit}}' "$lock" 2>/dev/null)
fi

# Nerves, Sobelow, Styler: fall back to mix.exs deps when mix.lock lacks them.
has_nerves=false has_sobelow=false has_styler=false
[[ -n "$nerves_version" ]]  && has_nerves=true
[[ -n "$sobelow_version" ]] && has_sobelow=true
[[ -n "$styler_version" ]]  && has_styler=true
! $has_nerves  && grep -q '{:nerves,' "$SIGNAL_DIR/mix.exs" 2>/dev/null  && has_nerves=true
! $has_sobelow && grep -q '{:sobelow,' "$SIGNAL_DIR/mix.exs" 2>/dev/null && has_sobelow=true
! $has_styler  && grep -q '{:styler,' "$SIGNAL_DIR/mix.exs" 2>/dev/null  && has_styler=true

has_exunit=false
[[ -d "$SIGNAL_DIR/test" ]] && has_exunit=true

# ── Elixir runtime ────────────────────────────────────────────────────────────
bl_version_seg "$IC_ELIXIR" Elixir "$elixir_version"
[[ -n "$otp_version" ]] && bl_data_seg "$IC_ERLANG" OTP "$otp_version"

# ── Phoenix ───────────────────────────────────────────────────────────────────
$has_phoenix && bl_version_seg "$IC_PHOENIX" Phoenix "$phoenix_version"

# ── Ash ───────────────────────────────────────────────────────────────────────
[[ -n "$ash_version" ]] && bl_version_seg "$IC_ASH" Ash "$ash_version"

# ── Nerves ────────────────────────────────────────────────────────────────────
$has_nerves && bl_version_seg "$IC_NERVES" Nerves "$nerves_version"

# Slot 4: Add-ons
[[ -n "$liveview_version" ]] && bl_version_seg "$IC_LV" LiveView "$liveview_version"
[[ -n "$ecto_version" ]] && bl_version_seg "$IC_DB" Ecto "$ecto_version"
[[ -n "$oban_version" ]] && bl_version_seg "$IC_QUEUE" Oban "$oban_version"
[[ -n "$absinthe_version" ]] && bl_version_seg "$IC_GRAPHQL" Absinthe "$absinthe_version"
[[ -n "$broadway_version" ]] && bl_version_seg "$IC_QUEUE" Broadway "$broadway_version"
[[ -n "$req_version" ]] && bl_version_seg "$IC_HTTP" Req "$req_version"

# Slot 5: Testing
$has_exunit && bl_version_seg "$IC_TEST" ExUnit ""

# Slot 6: Tooling
[[ -n "$credo_version" ]] && bl_version_seg "$IC_LINT" Credo "$credo_version"
[[ -n "$dialyxir_version" ]] && bl_version_seg "$IC_TYPE" Dialyxir "$dialyxir_version"
$has_sobelow && bl_version_seg "$IC_LINT" Sobelow "$sobelow_version"
$has_styler  && bl_version_seg "$IC_LINT" Styler "$styler_version"

bl_bar_finish "$_bar_gradient"
