#!/usr/bin/env bats
# Integration tests for parallel script bar execution and git bar gh timeouts.

bats_require_minimum_version 1.5.0
load '../helpers'

setup() {
  setup_fake_home
  setup_fake_proj
}

teardown() {
  teardown_fake_home
  teardown_fake_proj
}

@test "bars: multiple script bars run in parallel and preserve configured order" {
  mkdir -p "$FAKE_HOME/.claude/bottomline/bars"
  # Bar A waits briefly for Bar B to start (proving overlap — impossible if
  # sequential), and finishes after Bar B yet must still appear before Bar B.
  cat > "$FAKE_HOME/.claude/bottomline/bars/slow_a.sh" << EOF
#!/usr/bin/env bash
i=0
while [[ ! -f "$FAKE_PROJ/b_started" && \$i -lt 40 ]]; do
  sleep 0.05
  i=\$((i + 1))
done
if [[ -f "$FAKE_PROJ/b_started" ]]; then
  printf 'BAR_A_OVERLAP'
else
  printf 'BAR_A_SEQUENTIAL'
fi
EOF
  cat > "$FAKE_HOME/.claude/bottomline/bars/fast_b.sh" << EOF
#!/usr/bin/env bash
: > "$FAKE_PROJ/b_started"
printf 'BAR_B'
EOF

  bl_run '{}' '{"segments":{"enabled":[]},"bars":[{"script":"slow_a"},{"script":"fast_b"}]}'

  [[ "$BL_OUTPUT" == *"BAR_A_OVERLAP"*"BAR_B"* ]] || false
}

@test "bars: mixed script and inline bars preserve configured order" {
  mkdir -p "$FAKE_HOME/.claude/bottomline/bars"
  printf '#!/usr/bin/env bash\nprintf "SCRIPT_1"\n' > "$FAKE_HOME/.claude/bottomline/bars/s1.sh"
  printf '#!/usr/bin/env bash\nprintf "SCRIPT_2"\n' > "$FAKE_HOME/.claude/bottomline/bars/s2.sh"

  bl_run '{}' '{"segments":{"enabled":[]},"bars":[{"script":"s1"},{"segments":[{"content":"INLINE_MID"}]},{"script":"s2"}]}'
  [[ "$BL_OUTPUT" == *"SCRIPT_1"*"INLINE_MID"*"SCRIPT_2"* ]] || false
}

@test "git bar: hanging gh command times out and still renders branch" {
  git -C "$FAKE_PROJ" init -q -b main
  git -C "$FAKE_PROJ" config user.name "Test"
  git -C "$FAKE_PROJ" config user.email "test@example.com"
  git -C "$FAKE_PROJ" remote add origin "https://github.com/example/repo.git"
  printf 'x\n' > "$FAKE_PROJ/file.txt"
  git -C "$FAKE_PROJ" add file.txt
  git -C "$FAKE_PROJ" commit -q -m "init"

  mkdir -p "$FAKE_PROJ/bin"
  cat > "$FAKE_PROJ/bin/gh" << 'EOF'
#!/bin/sh
sleep 10
EOF
  chmod +x "$FAKE_PROJ/bin/gh"

  local start end elapsed
  start=$(date +%s)
  PATH="$FAKE_PROJ/bin:$PATH" bar_run git "$FAKE_PROJ"
  end=$(date +%s)
  elapsed=$(( end - start ))

  [[ "$BAR_OUTPUT" == *"main"* ]] || false
  # Both gh calls run in parallel with a 3s timeout, so total must be < 6s.
  (( elapsed < 6 )) || false
}
