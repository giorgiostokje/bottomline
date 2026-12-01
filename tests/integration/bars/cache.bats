#!/usr/bin/env bats
# Integration tests for mtime-based cache fingerprinting.
# Uses the go bar as a representative subject.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "cache: bar serves cached output within TTL when files unchanged" {
  printf 'module example.com/app\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ" 60
  local first="$BAR_OUTPUT"
  bar_run go "$FAKE_PROJ" 60
  [ "$BAR_OUTPUT" = "$first" ]
}

@test "cache: bar invalidates when watched file content changes within TTL" {
  printf 'module example.com/app\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  touch -t 202001010000 "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"1.22"* ]] || false
  # Overwrite go.mod — new content and new mtime
  printf 'module example.com/app\n\ngo 1.23\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"1.23"* ]] || false
}

@test "cache: bar invalidates when watched file is created within TTL" {
  printf 'module example.com/app\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" != *"workspace"* ]] || false
  touch "$FAKE_PROJ/go.work"
  bar_run go "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"workspace"* ]] || false
}

@test "cache: bar does not re-render when files unchanged within TTL" {
  printf 'module example.com/app\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  # Pin mtime so the fingerprint is known and stable across writes.
  touch -t 202001010000 "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"1.22"* ]] || false
  # Overwrite content but restore the same mtime — fingerprint is unchanged,
  # so the second run must serve the cached "1.22" render, not re-render "1.23".
  printf 'module example.com/app\n\ngo 1.23\n' > "$FAKE_PROJ/go.mod"
  touch -t 202001010000 "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"1.22"* ]] || false
  [[ "$BAR_OUTPUT" != *"1.23"* ]] || false
}

# ── New config signals are part of the cache key (60-minute TTL) ─────────────

@test "cache: shell bar re-renders when .editorconfig gains a shfmt key" {
  command -v shfmt > /dev/null 2>&1 && skip "shfmt installed on this machine"
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  bar_run shell "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" != *"shfmt"* ]] || false
  printf '[*]\nshell_variant = bash\n' > "$FAKE_PROJ/.editorconfig"
  bar_run shell "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"shfmt"* ]] || false
}

@test "cache: shell bar re-renders when .shellspec is created" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  bar_run shell "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" != *"ShellSpec"* ]] || false
  touch "$FAKE_PROJ/.shellspec"
  bar_run shell "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"ShellSpec"* ]] || false
}

@test "cache: ruby bar re-renders when .standard.yml is created" {
  printf "source 'https://rubygems.org'\n" > "$FAKE_PROJ/Gemfile"
  bar_run ruby "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" != *"Standard"* ]] || false
  printf 'ruby_version: 3.3\n' > "$FAKE_PROJ/.standard.yml"
  bar_run ruby "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"Standard"* ]] || false
}

@test "cache: ruby bar re-renders when .erb-lint.yml is created" {
  printf "source 'https://rubygems.org'\n" > "$FAKE_PROJ/Gemfile"
  bar_run ruby "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" != *"erb_lint"* ]] || false
  printf 'linters: {}\n' > "$FAKE_PROJ/.erb-lint.yml"
  bar_run ruby "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"erb_lint"* ]] || false
}

@test "cache: lua bar re-renders when selene.toml is created" {
  touch "$FAKE_PROJ/.lua-version"
  bar_run lua "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" != *"selene"* ]] || false
  printf 'std = "lua54"\n' > "$FAKE_PROJ/selene.toml"
  bar_run lua "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"selene"* ]] || false
}

@test "cache: lua bar re-renders when a plugin/ directory makes it a Neovim plugin" {
  mkdir -p "$FAKE_PROJ/lua"
  printf 'return {}\n' > "$FAKE_PROJ/lua/foo.lua"
  bar_run lua "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" != *"Neovim"* ]] || false
  mkdir -p "$FAKE_PROJ/plugin"
  printf 'require("foo")\n' > "$FAKE_PROJ/plugin/foo.lua"
  bar_run lua "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"Neovim"* ]] || false
}
