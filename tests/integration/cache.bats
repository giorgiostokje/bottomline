#!/usr/bin/env bats
# Integration tests for bar caching (bl_cache_path + bl_cache_write).
# Uses the go bar as the primary test vehicle (simple, reliable signal file).

bats_require_minimum_version 1.5.0
load '../helpers'

setup() {
  setup_fake_proj
  printf 'module example.com/app\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
}

teardown() {
  teardown_fake_proj  # removes $FAKE_PROJ and its .bl_cache subdir
}

# ── Cache miss ────────────────────────────────────────────────────────────────

@test "cache miss: go bar creates a cache file on first run" {
  bar_run go "$FAKE_PROJ" 60
  local count; count=$(find -L "$FAKE_PROJ/.bl_cache" -maxdepth 1 -name "bl_go_*.txt" 2>/dev/null | wc -l | tr -d ' ')
  [ "$count" -ge 1 ]
}

@test "cache miss: go bar cache file contains rendered output" {
  bar_run go "$FAKE_PROJ" 60
  local cache_file; cache_file=$(find -L "$FAKE_PROJ/.bl_cache" -maxdepth 1 -name "bl_go_*.txt" 2>/dev/null | head -1)
  [ -n "$cache_file" ]
  [[ "$(strip_ansi < "$cache_file")" == *"Go"* ]] || false
}

# ── Cache hit ─────────────────────────────────────────────────────────────────

@test "cache hit: go bar invalidates cache when watched file is removed" {
  bar_run go "$FAKE_PROJ" 60   # populates cache
  rm "$FAKE_PROJ/go.mod"       # remove the watched file
  bar_run go "$FAKE_PROJ" 60   # cache is invalidated due to mtime fingerprint change
  [[ "$BAR_OUTPUT" == "" ]] || false    # bar exits silently when signal file is gone
}

@test "cache hit: go bar output is identical on cache hit" {
  bar_run go "$FAKE_PROJ" 60
  local first_output="$BAR_OUTPUT"
  bar_run go "$FAKE_PROJ" 60
  [ "$BAR_OUTPUT" = "$first_output" ]
}

# ── TTL=0 bypass ──────────────────────────────────────────────────────────────

@test "TTL=0: go bar writes no cache file" {
  bar_run go "$FAKE_PROJ" 0
  local count; count=$(find -L "$FAKE_PROJ/.bl_cache" -maxdepth 1 -name "bl_go_*.txt" 2>/dev/null | wc -l | tr -d ' ')
  [ "$count" -eq 0 ]
}

@test "TTL=0: removing signal file causes empty output (no stale cache served)" {
  bar_run go "$FAKE_PROJ" 0
  rm "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ" 0
  local stripped; stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}
