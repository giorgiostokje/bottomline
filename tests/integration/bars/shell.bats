#!/usr/bin/env bats
# Integration tests for the shell bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "shell: exits silently when no shell scripts at project root" {
  bar_run shell "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "shell: renders bash and version when a .sh file is present" {
  printf '#!/usr/bin/env bash\necho hello\n' > "$FAKE_PROJ/install.sh"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"bash"* ]] || false
  [[ "$BAR_OUTPUT" == *"v"* ]] || false
}

@test "shell: reads target shell from .shellcheckrc" {
  printf '#!/usr/bin/env bash\necho hello\n' > "$FAKE_PROJ/run.sh"
  printf 'shell=sh\n' > "$FAKE_PROJ/.shellcheckrc"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"sh"* ]] || false
}

@test "shell: defaults to bash when .shellcheckrc is absent" {
  printf '#!/usr/bin/env bash\necho hello\n' > "$FAKE_PROJ/install.sh"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"bash"* ]] || false
}

@test "shell: shows shellcheck version when shellcheck is installed" {
  command -v shellcheck > /dev/null 2>&1 || skip "shellcheck not installed"
  printf '#!/usr/bin/env bash\n' > "$FAKE_PROJ/test.sh"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ShellCheck"* ]] || false
}

@test "shell: renders bats when binary on PATH" {
  printf '#!/bin/bash\necho hi\n' > "$FAKE_PROJ/foo.sh"
  printf '#!/bin/sh\necho "Bats 1.10.0"\n' > "$FAKE_PROJ/bats"
  chmod +x "$FAKE_PROJ/bats"
  PATH="$FAKE_PROJ:$PATH" bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"bats"* ]] || false
}

@test "shell: renders bats when .bats files exist in project" {
  printf '#!/bin/bash\necho hi\n' > "$FAKE_PROJ/foo.sh"
  mkdir -p "$FAKE_PROJ/tests"
  printf '#!/usr/bin/env bats\n@test "ok" { true; }\n' > "$FAKE_PROJ/tests/foo.bats"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"bats"* ]] || false
}

@test "shell: renders make when Makefile exists" {
  printf '#!/bin/bash\necho hi\n' > "$FAKE_PROJ/foo.sh"
  printf 'all:\n\t@echo ok\n' > "$FAKE_PROJ/Makefile"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"make"* ]] || false
}

# ── Testing frameworks beside bats (slot 5) ───────────────────────────────────

@test "shell: renders ShellSpec when .shellspec exists" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  printf -- '--require spec_helper\n' > "$FAKE_PROJ/.shellspec"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ShellSpec"* ]] || false
}

@test "shell: renders ShellSpec when spec/*_spec.sh exists" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  mkdir -p "$FAKE_PROJ/spec"
  printf 'Describe "foo"\nEnd\n' > "$FAKE_PROJ/spec/foo_spec.sh"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ShellSpec"* ]] || false
}

@test "shell: renders bashunit when lib/bashunit exists" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  mkdir -p "$FAKE_PROJ/lib"
  printf '#!/bin/bash\n' > "$FAKE_PROJ/lib/bashunit"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"bashunit"* ]] || false
}

@test "shell: renders bashunit when binary on PATH" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  local bin; bin=$(mktemp -d)
  printf '#!/bin/sh\n' > "$bin/bashunit"; chmod +x "$bin/bashunit"
  PATH="$bin:$PATH" bar_run shell "$FAKE_PROJ"
  rm -rf "$bin"
  [[ "$BAR_OUTPUT" == *"bashunit"* ]] || false
}

@test "shell: renders shUnit2 when a shunit2 file is vendored" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  mkdir -p "$FAKE_PROJ/test/lib"
  printf '#!/bin/sh\n' > "$FAKE_PROJ/test/lib/shunit2"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"shUnit2"* ]] || false
}

@test "shell: renders shUnit2 when a test script sources shunit2" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  mkdir -p "$FAKE_PROJ/tests"
  printf '#!/bin/sh\ntestOk() { :; }\n. shunit2\n' > "$FAKE_PROJ/tests/foo_test.sh"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"shUnit2"* ]] || false
}

@test "shell: no ShellSpec, bashunit or shUnit2 without their signals" {
  command -v bashunit > /dev/null 2>&1 && skip "bashunit installed on this machine"
  printf '#!/bin/bash\necho shunit\n' > "$FAKE_PROJ/foo.sh"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"ShellSpec"* ]] || false
  [[ "$BAR_OUTPUT" != *"bashunit"* ]] || false
  [[ "$BAR_OUTPUT" != *"shUnit2"* ]] || false
}

@test "shell: testing frameworks render bats, ShellSpec, bashunit, shUnit2 in order" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  mkdir -p "$FAKE_PROJ/tests" "$FAKE_PROJ/lib"
  printf '@test "ok" { true; }\n' > "$FAKE_PROJ/tests/a.bats"
  touch "$FAKE_PROJ/.shellspec" "$FAKE_PROJ/lib/bashunit" "$FAKE_PROJ/lib/shunit2"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"bats"*"ShellSpec"*"bashunit"*"shUnit2"* ]] || false
}

# ── shfmt (slot 6) ────────────────────────────────────────────────────────────

@test "shell: renders shfmt when binary on PATH" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  local bin; bin=$(mktemp -d)
  printf '#!/bin/sh\n' > "$bin/shfmt"; chmod +x "$bin/shfmt"
  PATH="$bin:$PATH" bar_run shell "$FAKE_PROJ"
  rm -rf "$bin"
  [[ "$BAR_OUTPUT" == *"shfmt"* ]] || false
}

@test "shell: renders shfmt when .editorconfig sets shell_variant" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  printf '[*]\nshell_variant = bash\n' > "$FAKE_PROJ/.editorconfig"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"shfmt"* ]] || false
}

@test "shell: renders shfmt when .editorconfig has a [*.sh] section" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  printf '[*.sh]\nindent_style = space\n' > "$FAKE_PROJ/.editorconfig"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"shfmt"* ]] || false
}

@test "shell: no shfmt when .editorconfig does not configure shell files" {
  command -v shfmt > /dev/null 2>&1 && skip "shfmt installed on this machine"
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  printf '[*.md]\nindent_style = space\n' > "$FAKE_PROJ/.editorconfig"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"shfmt"* ]] || false
}

@test "shell: shfmt renders after testing and before make" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  touch "$FAKE_PROJ/.shellspec"
  printf '[*.sh]\n' > "$FAKE_PROJ/.editorconfig"
  printf 'all:\n\t@true\n' > "$FAKE_PROJ/Makefile"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ShellSpec"*"shfmt"*"make"* ]] || false
}

# ── BOTTOMLINE_SIGNAL_DIR: config file beside a manifest in a subdirectory ───

@test "shell: renders ShellSpec from .shellspec in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/scripts"
  printf '#!/bin/bash\n' > "$FAKE_PROJ/scripts/foo.sh"
  printf -- '--require spec_helper\n' > "$FAKE_PROJ/scripts/.shellspec"
  bar_run shell "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/scripts"
  [[ "$BAR_OUTPUT" == *"ShellSpec"* ]] || false
}

# ── Fix round 4 ───────────────────────────────────────────────────────────────

@test "shell: no shfmt for a generic [*.{js,sh}] section with indent_style only" {
  command -v shfmt > /dev/null 2>&1 && skip "shfmt installed on this machine"
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  printf 'root = true\n[*.{js,sh}]\nindent_style = space\n' > "$FAKE_PROJ/.editorconfig"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"bash"* ]] || false
  [[ "$BAR_OUTPUT" != *"shfmt"* ]] || false
}

@test "shell: renders shfmt for a shfmt-only key in a generic section" {
  printf '#!/bin/bash\n' > "$FAKE_PROJ/foo.sh"
  printf '[*]\nswitch_case_indent = true\n' > "$FAKE_PROJ/.editorconfig"
  bar_run shell "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"shfmt"* ]] || false
}

@test "shell: renders shfmt from .editorconfig at the project root (SIGNAL_DIR subdirectory)" {
  mkdir -p "$FAKE_PROJ/scripts"
  printf '#!/bin/bash\n' > "$FAKE_PROJ/scripts/foo.sh"
  printf '[*]\nbinary_next_line = true\n' > "$FAKE_PROJ/.editorconfig"
  bar_run shell "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/scripts"
  [[ "$BAR_OUTPUT" == *"shfmt"* ]] || false
}
