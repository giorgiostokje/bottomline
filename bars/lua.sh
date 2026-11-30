#!/usr/bin/env bash
# Bottomline bar: Lua ecosystem bar
# Renders for projects ($SIGNAL_DIR: the project root, or the subdirectory that
# auto-bar detection found) with .luarc.json, .luarc.jsonc, .lua-version, a *.rockspec
# file, or a Lua module tree at the root (lua/*.lua, lua/*/init.lua, plugin/*.lua —
# the layout of a Neovim plugin). Keep in sync with auto_bars.scripts in settings.json.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0
SIGNAL_DIR="${BOTTOMLINE_SIGNAL_DIR:-$PROJ}"

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

_bl_rockspec=''
for _f in "$SIGNAL_DIR"/*.rockspec; do [[ -f "$_f" ]] && { _bl_rockspec=$_f; break; }; done
bl_bar_init lua "#c8d8e8" "#5b9bd5" '["#000820","#001840"]' \
  "$SIGNAL_DIR/.luarc.json" "$SIGNAL_DIR/.luarc.jsonc" "$SIGNAL_DIR/.lua-version" ${_bl_rockspec:+"$_bl_rockspec"} \
  "$PROJ/.luarc.json" "$PROJ/.luarc.jsonc" "$SIGNAL_DIR/selene.toml" "$PROJ/selene.toml" \
  "$SIGNAL_DIR/lua" "$SIGNAL_DIR/plugin"

_lua_signal=false
[[ -f "$SIGNAL_DIR/.luarc.json" ]]  && _lua_signal=true
[[ -f "$SIGNAL_DIR/.luarc.jsonc" ]] && _lua_signal=true
[[ -f "$SIGNAL_DIR/.lua-version" ]] && _lua_signal=true
for _f in "$SIGNAL_DIR"/*.rockspec; do [[ -f "$_f" ]] && _lua_signal=true && break; done
for _f in "$SIGNAL_DIR"/lua/*.lua "$SIGNAL_DIR"/lua/*/init.lua "$SIGNAL_DIR"/plugin/*.lua; do
  [[ -f "$_f" ]] && _lua_signal=true && break
done
$_lua_signal || exit 0

bl_icon_set IC_LUA  $'\xee\x9c\xae' '🌙'  # U+E72E  nf-seti-lua
bl_icon_set IC_PKG  $'\xef\x80\xbc' '📦'  # U+F0BC  nf-fa-cube
bl_icon_set IC_GAME $'\xef\x84\xa2' '🎮'  # U+F122  nf-fa-gamepad  (LOVE2D)
bl_icon_set IC_TEST $'\xef\x81\x80' '🧪'  # U+F040  nf-fa-pencil
bl_icon_set IC_LINT $'\xef\x80\x8c' '✓'   # U+F00C  nf-fa-check
bl_icon_set IC_NVIM $'\xef\x8d\xaf' '🌿'  # U+F36F  nf-linux-neovim
bl_icon_set IC_LSP  $'\xef\x80\xae' '🔎'  # U+F02E  nf-fa-search (language server / type checker)

# ── Slot 1: Runtime — Lua version ─────────────────────────────────────────────
lua_version=''
# Priority 1: .lua-version file
if [[ -f "$SIGNAL_DIR/.lua-version" ]]; then
  lua_version=$(tr -d '[:space:]' < "$SIGNAL_DIR/.lua-version")
fi
# Priority 2: runtime.version in .luarc.json
if [[ -z "$lua_version" ]] && _luarc=$(bl_config_path .luarc.json); then
  lua_version=$(grep -o '"version"[[:space:]]*:[[:space:]]*"[^"]*"' "$_luarc" 2>/dev/null \
    | grep -oE '[0-9]+\.[0-9]+' | head -1)
fi
# Priority 3: lua binary on PATH
if [[ -z "$lua_version" ]]; then
  _lua_raw=$(lua -v 2>&1)
  _lua_exit=$?
  (( _lua_exit != 0 )) && bl_log debug lua "lua -v exit=${_lua_exit}"
  lua_version=$(printf '%s' "$_lua_raw" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
fi

# ── Slot 2: Package manager — LuaRocks ────────────────────────────────────────
has_luarocks=false
luarocks_version=''
_has_rockspec=false
for _f in "$SIGNAL_DIR"/*.rockspec; do [[ -f "$_f" ]] && _has_rockspec=true && break; done
if command -v luarocks > /dev/null 2>&1; then
  has_luarocks=true
  _luarocks_raw=$(luarocks --version 2>/dev/null)
  _luarocks_exit=$?
  (( _luarocks_exit != 0 )) && bl_log debug lua "luarocks --version exit=${_luarocks_exit}"
  luarocks_version=$(printf '%s' "$_luarocks_raw" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
elif $_has_rockspec; then
  has_luarocks=true
fi

# ── Slot 3: Framework ─────────────────────────────────────────────────────────
framework=''
framework_icon="$IC_GAME"
# LÖVE (Love2D): conf.lua is Love2D-specific
[[ -f "$SIGNAL_DIR/conf.lua" ]] && framework='LÖVE'
# OpenResty: nginx.conf with Lua directives
if [[ -z "$framework" && -f "$SIGNAL_DIR/nginx.conf" ]]; then
  grep -qE 'lua_package_path|content_by_lua' "$SIGNAL_DIR/nginx.conf" 2>/dev/null && framework='OpenResty'
fi
# Lapis: config.moon or config.lua containing "lapis"
if [[ -z "$framework" ]]; then
  for _lapis_cfg in "$SIGNAL_DIR/config.moon" "$SIGNAL_DIR/config.lua"; do
    if [[ -f "$_lapis_cfg" ]] && grep -qi 'lapis' "$_lapis_cfg" 2>/dev/null; then
      framework='Lapis'
      break
    fi
  done
fi

# Neovim plugin: a lua/ module tree plus one Neovim-only signal — a plugin/
# runtime dir, a repo name ending in .nvim (the community naming convention),
# or a rockspec that names neovim/nvim (e.g. labels = { "neovim" }).
# lua/ alone is not enough: plain Lua libraries use it too.
if [[ -z "$framework" && -d "$SIGNAL_DIR/lua" ]]; then
  _nvim=false
  [[ -d "$SIGNAL_DIR/plugin" ]] && _nvim=true
  [[ "$(basename "$PROJ")" == *.nvim ]] && _nvim=true
  if ! $_nvim; then
    for _f in "$SIGNAL_DIR"/*.rockspec; do
      [[ -f "$_f" ]] && grep -qiE 'neovim|nvim' "$_f" 2>/dev/null && _nvim=true && break
    done
  fi
  $_nvim && { framework='Neovim plugin'; framework_icon="$IC_NVIM"; }
fi

# ── Slot 5: Testing ───────────────────────────────────────────────────────────
has_busted=false
has_luaunit=false
if command -v busted > /dev/null 2>&1; then
  has_busted=true
fi
if ! $has_busted; then
  for _f in "$SIGNAL_DIR"/*.rockspec; do [[ -f "$_f" ]] && grep -qE 'busted' "$_f" 2>/dev/null && has_busted=true && break; done
fi
# LuaUnit — only check if Busted not found (Busted suppresses LuaUnit)
if ! $has_busted; then
  for _f in "$SIGNAL_DIR"/*.rockspec; do [[ -f "$_f" ]] && grep -q 'luaunit' "$_f" 2>/dev/null && has_luaunit=true && break; done
fi

# ── Slot 6: Tooling ───────────────────────────────────────────────────────────
has_luacheck=false
has_stylua=false
# Luacheck: binary, config file, or rockspec dep
if command -v luacheck > /dev/null 2>&1; then
  has_luacheck=true
elif bl_config_file .luacheckrc; then
  has_luacheck=true
else
  for _f in "$SIGNAL_DIR"/*.rockspec; do [[ -f "$_f" ]] && grep -q 'luacheck' "$_f" 2>/dev/null && has_luacheck=true && break; done
fi
# selene: config file (selene.toml is required for a selene project)
has_selene=false
bl_config_file selene.toml && has_selene=true
# lua-language-server (LuaLS): its config file .luarc.json / .luarc.jsonc
has_luals=false
bl_config_file .luarc.json .luarc.jsonc && has_luals=true
# StyLua: binary or config file
if command -v stylua > /dev/null 2>&1; then
  has_stylua=true
elif bl_config_file .stylua.toml stylua.toml; then
  has_stylua=true
fi

# ── Slot 1: Runtime ───────────────────────────────────────────────────────────
bl_clean_to lua_version "$lua_version"
lua_seg="${FG_ACCENT}${IC_LUA} ${FG_TEXT}Lua"
[[ -n "$lua_version" ]] && lua_seg+=" ${N}${FG_ACCENT}${lua_version}"
add_seg "$lua_seg"

# ── Slot 2: Package manager ───────────────────────────────────────────────────
$has_luarocks && bl_seg "$IC_PKG" LuaRocks "$luarocks_version"

# ── Slot 3: Framework ─────────────────────────────────────────────────────────
[[ -n "$framework" ]] && bl_seg "$framework_icon" "$framework"

# ── Slot 5: Testing ───────────────────────────────────────────────────────────
$has_busted   && bl_seg "$IC_TEST" Busted
$has_luaunit  && bl_seg "$IC_TEST" LuaUnit

# ── Slot 6: Tooling ───────────────────────────────────────────────────────────
# Static analysis order: linters (Luacheck, selene) → LuaLS → formatter (StyLua)
$has_luacheck && bl_seg "$IC_LINT" Luacheck
$has_selene   && bl_seg "$IC_LINT" selene
$has_luals    && bl_seg "$IC_LSP" LuaLS
$has_stylua   && bl_seg "$IC_LINT" StyLua

bl_bar_finish "$_bar_gradient"
