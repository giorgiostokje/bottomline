#!/usr/bin/env bats
# Integration tests for the lua bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "lua: exits silently when no signal files present" {
  bar_run lua "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "lua: renders when .luarc.json present" {
  printf '{"runtime":{"version":"Lua 5.4"}}\n' > "$FAKE_PROJ/.luarc.json"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Lua"* ]] || false
}

@test "lua: renders when .lua-version present" {
  printf '5.4\n' > "$FAKE_PROJ/.lua-version"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Lua"* ]] || false
}

@test "lua: renders when *.rockspec present" {
  printf 'package = "myapp"\nversion = "1.0-1"\n' > "$FAKE_PROJ/myapp-1.0-1.rockspec"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Lua"* ]] || false
}

@test "lua: shows Lua version from .lua-version file" {
  printf '5.4\n' > "$FAKE_PROJ/.lua-version"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"5.4"* ]] || false
}

@test "lua: shows Lua version from .luarc.json" {
  printf '{"runtime":{"version":"Lua 5.4"}}\n' > "$FAKE_PROJ/.luarc.json"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"5.4"* ]] || false
}

@test "lua: shows LuaRocks when .rockspec present" {
  printf 'package = "myapp"\nversion = "1.0-1"\ndependencies = {"lua >= 5.4"}\n' \
    > "$FAKE_PROJ/myapp-1.0-1.rockspec"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"LuaRocks"* ]] || false
}

@test "lua: shows LOVE framework when conf.lua present" {
  touch "$FAKE_PROJ/.luarc.json"
  touch "$FAKE_PROJ/conf.lua"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"LÖVE"* ]] || false
}

@test "lua: shows Busted when detected in rockspec" {
  printf 'package = "myapp"\nversion = "1.0-1"\ndependencies = {\n  "lua >= 5.4",\n  "busted >= 2.0"\n}\n' \
    > "$FAKE_PROJ/myapp-1.0-1.rockspec"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Busted"* ]] || false
}

@test "lua: Busted suppresses LuaUnit when both in rockspec" {
  printf 'package = "myapp"\nversion = "1.0-1"\ndependencies = {\n  "lua >= 5.4",\n  "busted >= 2.0",\n  "luaunit >= 3.0"\n}\n' \
    > "$FAKE_PROJ/myapp-1.0-1.rockspec"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Busted"* ]] || false
  [[ "$BAR_OUTPUT" != *"LuaUnit"* ]] || false
}

@test "lua: shows Luacheck when .luacheckrc present" {
  touch "$FAKE_PROJ/.luarc.json"
  touch "$FAKE_PROJ/.luacheckrc"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Luacheck"* ]] || false
}

@test "lua: shows StyLua when .stylua.toml present" {
  touch "$FAKE_PROJ/.luarc.json"
  touch "$FAKE_PROJ/.stylua.toml"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"StyLua"* ]] || false
}

# ── Neovim plugin (slot 3) ────────────────────────────────────────────────────

@test "lua: shows Neovim plugin when lua/ and plugin/ dirs present" {
  touch "$FAKE_PROJ/.luarc.json"
  mkdir -p "$FAKE_PROJ/lua/foo" "$FAKE_PROJ/plugin"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Neovim plugin"* ]] || false
}

@test "lua: shows Neovim plugin when repo name ends in .nvim" {
  proj="$FAKE_PROJ/foo.nvim"
  mkdir -p "$proj/lua/foo"
  touch "$proj/.stylua.toml" "$proj/.luarc.json"
  bar_run lua "$proj"
  [[ "$BAR_OUTPUT" == *"Neovim plugin"* ]] || false
}

@test "lua: shows Neovim plugin when rockspec names neovim" {
  mkdir -p "$FAKE_PROJ/lua/foo"
  printf 'package = "foo"\nversion = "1.0-1"\ndescription = {\n  labels = { "neovim" }\n}\n' \
    > "$FAKE_PROJ/foo-1.0-1.rockspec"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Neovim plugin"* ]] || false
}

@test "lua: lua/ dir alone is not a Neovim plugin" {
  touch "$FAKE_PROJ/.luarc.json"
  mkdir -p "$FAKE_PROJ/lua/foo"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Lua"* ]] || false
  [[ "$BAR_OUTPUT" != *"Neovim"* ]] || false
}

# ── Static analysis (slot 6) ──────────────────────────────────────────────────

@test "lua: shows selene when selene.toml present" {
  touch "$FAKE_PROJ/.lua-version"
  printf 'std = "lua54"\n' > "$FAKE_PROJ/selene.toml"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"selene"* ]] || false
}

@test "lua: shows LuaLS when .luarc.json present" {
  printf '{"runtime":{"version":"Lua 5.4"}}\n' > "$FAKE_PROJ/.luarc.json"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"LuaLS"* ]] || false
}

@test "lua: shows LuaLS when .luarc.jsonc present" {
  printf '{}\n' > "$FAKE_PROJ/.luarc.jsonc"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"LuaLS"* ]] || false
}

@test "lua: framework and static analysis order" {
  touch "$FAKE_PROJ/.luarc.json" "$FAKE_PROJ/.luacheckrc" "$FAKE_PROJ/selene.toml" "$FAKE_PROJ/.stylua.toml"
  mkdir -p "$FAKE_PROJ/lua/foo" "$FAKE_PROJ/plugin"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Neovim plugin | "*"Luacheck | selene | LuaLS | StyLua"* ]] || false
}

# ── Version 2 fixes ───────────────────────────────────────────────────────────

@test "lua: shows Luacheck from rockspec dependency without .luacheckrc" {
  printf 'package = "myapp"\nversion = "1.0-1"\ndependencies = {\n  "lua >= 5.4",\n  "luacheck >= 1.1"\n}\n' \
    > "$FAKE_PROJ/myapp-1.0-1.rockspec"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Luacheck"* ]] || false
}

@test "lua: renders for a Neovim plugin with no Lua config file" {
  mkdir -p "$FAKE_PROJ/lua/foo" "$FAKE_PROJ/plugin"
  printf 'return {}\n' > "$FAKE_PROJ/lua/foo/init.lua"
  printf 'command! Foo lua require("foo")\n' > "$FAKE_PROJ/plugin/foo.vim"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Lua"* ]] || false
  [[ "$BAR_OUTPUT" == *"Neovim plugin"* ]] || false
}

@test "lua: renders when plugin/*.lua present" {
  mkdir -p "$FAKE_PROJ/plugin"
  printf 'vim.g.loaded_foo = 1\n' > "$FAKE_PROJ/plugin/foo.lua"
  bar_run lua "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Lua"* ]] || false
}

# ── BOTTOMLINE_SIGNAL_DIR: config file beside a manifest in a subdirectory ───

@test "lua: shows Luacheck from .luacheckrc in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/game"
  touch "$FAKE_PROJ/game/.luarc.json" "$FAKE_PROJ/game/.luacheckrc"
  bar_run lua "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/game"
  [[ "$BAR_OUTPUT" == *"Lua"* ]] || false
  [[ "$BAR_OUTPUT" == *"Luacheck"* ]] || false
}

@test "lua: shows StyLua from a project-root .stylua.toml with a SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/game"
  touch "$FAKE_PROJ/game/.luarc.json" "$FAKE_PROJ/.stylua.toml"
  bar_run lua "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/game"
  [[ "$BAR_OUTPUT" == *"StyLua"* ]] || false
}

# ── Config files at the project root (SIGNAL_DIR subdirectory) ───────────────

@test "lua: reads the Lua version from .luarc.json at the project root" {
  mkdir -p "$FAKE_PROJ/mod"
  touch "$FAKE_PROJ/mod/x-1.0-1.rockspec"
  printf '{"runtime":{"version":"Lua 5.3"}}\n' > "$FAKE_PROJ/.luarc.json"
  PATH="/usr/bin:/bin" bar_run lua "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/mod"
  [[ "$BAR_OUTPUT" == *"5.3"* ]] || false
}
