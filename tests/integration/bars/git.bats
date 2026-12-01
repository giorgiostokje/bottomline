#!/usr/bin/env bats
# Integration tests for the git bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup() {
  setup_fake_proj
  git -C "$FAKE_PROJ" init -b main 2>/dev/null \
    || { git -C "$FAKE_PROJ" init && git -C "$FAKE_PROJ" checkout -b main 2>/dev/null; }
  git -C "$FAKE_PROJ" config user.email "test@example.com"
  git -C "$FAKE_PROJ" config user.name "TestUser"
  printf 'hello\n' > "$FAKE_PROJ/README.md"
  git -C "$FAKE_PROJ" add .
  git -C "$FAKE_PROJ" commit -m "initial" 2>/dev/null
}

teardown() { teardown_fake_proj; }

@test "git: exits silently when PROJ has no .git directory" {
  local empty_dir
  empty_dir=$(mktemp -d)
  bar_run git "$empty_dir"
  rm -rf "$empty_dir"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "git: renders branch name" {
  bar_run git "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"main"* ]] || false
}

@test "git: renders clean status on clean repo" {
  bar_run git "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"clean"* ]] || false
}

@test "git: renders change stats when uncommitted modifications exist" {
  printf 'hello\nworld\n' > "$FAKE_PROJ/README.md"
  bar_run git "$FAKE_PROJ"
  # Dirty repo shows line-stat format: +N -N (plus separator chars)
  [[ "$BAR_OUTPUT" != *"clean"* ]] || false
  [[ "$BAR_OUTPUT" == *"+"* ]] || false
}

@test "git: renders last commit author and age" {
  bar_run git "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"TestUser"* ]] || false
}

# ── Operation in progress / conflicts ─────────────────────────────────────────

# Two branches that both change README.md, so merging or replaying conflicts.
_diverge() {
  git -C "$FAKE_PROJ" checkout -q -b topic
  printf 'topic one\n' > "$FAKE_PROJ/README.md"
  git -C "$FAKE_PROJ" commit -qam "topic 1"
  printf 'topic two\n' > "$FAKE_PROJ/README.md"
  git -C "$FAKE_PROJ" commit -qam "topic 2"
  git -C "$FAKE_PROJ" checkout -q main
  printf 'main\n' > "$FAKE_PROJ/README.md"
  git -C "$FAKE_PROJ" commit -qam "main change"
}

@test "git: no operation or conflict segment when nothing is in progress" {
  bar_run git "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"rebase"* ]] || false
  [[ "$BAR_OUTPUT" != *"merge"* ]] || false
  [[ "$BAR_OUTPUT" != *"conflict"* ]] || false
}

@test "git: merge in progress shows merge and the conflict count" {
  _diverge
  git -C "$FAKE_PROJ" merge -q topic > /dev/null 2>&1 || true
  bar_run git "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"merge"* ]] || false
  [[ "$BAR_OUTPUT" == *"1 conflict"* ]] || false
  [[ "$BAR_OUTPUT" != *"1 conflicts"* ]] || false
}

@test "git: rebase in progress shows step N/M" {
  _diverge
  git -C "$FAKE_PROJ" checkout -q topic
  GIT_EDITOR=true git -C "$FAKE_PROJ" rebase -q main > /dev/null 2>&1 || true
  bar_run git "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"rebase"*"1/2"* ]] || false
  [[ "$BAR_OUTPUT" == *"1 conflict"* ]] || false
}

@test "git: operation renders before conflicts and before changes" {
  _diverge
  git -C "$FAKE_PROJ" merge -q topic > /dev/null 2>&1 || true
  bar_run git "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"main"*"merge"*"conflict"*"+"* ]] || false
}

@test "git: cherry-pick in progress is shown" {
  _diverge
  git -C "$FAKE_PROJ" cherry-pick topic > /dev/null 2>&1 || true
  bar_run git "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"cherry-pick"* ]] || false
}

@test "git: revert in progress is shown" {
  printf 'second\n' > "$FAKE_PROJ/README.md"
  git -C "$FAKE_PROJ" commit -qam "second"
  printf 'third\n' > "$FAKE_PROJ/README.md"
  git -C "$FAKE_PROJ" commit -qam "third"
  git -C "$FAKE_PROJ" revert --no-edit HEAD~1 > /dev/null 2>&1 || true
  bar_run git "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"revert"* ]] || false
}

@test "git: bisect in progress is shown" {
  git -C "$FAKE_PROJ" bisect start > /dev/null 2>&1
  bar_run git "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"bisect"* ]] || false
}

@test "git: operation in progress is read from a linked worktree's own git dir" {
  _diverge
  local wt; wt="$(mktemp -d)/wt"
  git -C "$FAKE_PROJ" worktree add -q "$wt" topic > /dev/null 2>&1
  GIT_EDITOR=true git -C "$wt" rebase -q main > /dev/null 2>&1 || true
  bar_run git "$wt"
  local wt_out="$BAR_OUTPUT"
  bar_run git "$FAKE_PROJ"
  rm -rf "$(dirname "$wt")"
  [[ "$wt_out" == *"rebase"*"1/2"* ]] || false
  [[ "$BAR_OUTPUT" != *"rebase"* ]] || false
}
