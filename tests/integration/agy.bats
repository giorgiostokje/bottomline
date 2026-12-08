#!/usr/bin/env bats
# Integration tests for Antigravity CLI (agy) payload, config, theme, and bar
# resolution.

bats_require_minimum_version 1.5.0
load '../helpers'

setup() {
  setup_fake_home
  export BOTTOMLINE_CACHE_DIR="$FAKE_HOME/cache"
  mkdir -p "$BOTTOMLINE_CACHE_DIR"
}

teardown() {
  teardown_fake_home
  cleanup_transcript
}

_only() {
  local segs="$1"
  printf '{"segments":{"enabled":[%s]}}' \
    "$(printf '%s' "$segs" | sed 's/[^,]*/"&"/g')"
}

# ---------------------------------------------------------------------------
# Full payload rendering
# ---------------------------------------------------------------------------

@test "agy: renders model, effort, context, quota, and cost from payload" {
  local json='{
    "product": "antigravity",
    "cwd": "/tmp/my-app",
    "workspace": {"current_dir": "/tmp/my-app"},
    "model": {"id": "Gemini 4 Argon (Medium)", "display_name": "Gemini 4 Argon (Medium)", "effort": "medium"},
    "context_window": {
      "total_input_tokens": 88244,
      "total_output_tokens": 61074,
      "context_window_size": 1048576,
      "used_percentage": 14.24,
      "current_usage": {
        "input_tokens": 63382,
        "output_tokens": 346,
        "cache_creation_input_tokens": 0,
        "cache_read_input_tokens": 20857
      }
    },
    "quota": {
      "gemini-weekly": {
        "remaining_fraction": 0.9378,
        "reset_time": "2026-07-06T07:50:32Z",
        "reset_in_seconds": 560580
      }
    },
    "cost": {"total_usd": 0.4213, "subagent_usd": 0, "estimated": false}
  }'

  bl_run "$json" "$(_only model,effort,context,prompt_cache,directory,usage_7d,cost)"
  [[ "$BL_OUTPUT" == *"Gemini 4 Argon (Medium)"* ]] || false
  [[ "$BL_OUTPUT" == *"medium"* ]] || false
  [[ "$BL_OUTPUT" == *"84k/1049k"* ]] || false
  [[ "$BL_OUTPUT" == *"my-app"* ]] || false
  [[ "$BL_OUTPUT" == *"6%"* ]] || false
  [[ "$BL_OUTPUT" == *"6d11h"* ]] || false
  [[ "$BL_OUTPUT" == *'$0.42'* ]] || false
  [[ "$BL_OUTPUT" != *"warm"* && "$BL_OUTPUT" != *"cold"* ]] || false
}

# ---------------------------------------------------------------------------
# Context window handling
# ---------------------------------------------------------------------------

@test "agy: context falls back to used_percentage when current_usage is null" {
  local json='{
    "product": "antigravity",
    "context_window": {
      "context_window_size": 1000000,
      "used_percentage": 25.5,
      "current_usage": null
    }
  }'
  bl_run "$json" "$(_only context)"
  [[ "$BL_OUTPUT" == *"255k/1000k"* ]] || false
}

@test "agy: context is hidden when context_window_size is 0" {
  local json='{
    "product": "antigravity",
    "context_window": {
      "context_window_size": 0,
      "current_usage": null
    }
  }'
  bl_run "$json" "$(_only context)"
  stripped=$(printf '%s' "$BL_OUTPUT" | tr -d ' \n')
  [ -z "$stripped" ]
}

@test "agy: context renders 0k before first response without reading transcript" {
  make_session
  usage_line msg_a 90000 10 >> "$TRANSCRIPT_PATH"
  local json="{\"product\":\"antigravity\",\"transcript_path\":\"$TRANSCRIPT_PATH\",\"context_window\":{\"context_window_size\":1000000,\"current_usage\":null}}"
  bl_run "$json" "$(_only context)"
  [[ "$BL_OUTPUT" == *"0k/1000k"* ]] || false
  [ -z "$(ls -A "$BOTTOMLINE_CACHE_DIR")" ]
}

# ---------------------------------------------------------------------------
# Token totals & cost
# ---------------------------------------------------------------------------

@test "agy: tokens_in and tokens_out come from payload without reading transcript" {
  make_session
  usage_line msg_a 9999 8888 >> "$TRANSCRIPT_PATH"
  local json="{\"product\":\"antigravity\",\"transcript_path\":\"$TRANSCRIPT_PATH\",\"context_window\":{\"total_input_tokens\":88244,\"total_output_tokens\":61074}}"
  bl_run "$json" "$(_only tokens_in,tokens_out)"
  [[ "$BL_OUTPUT" == *"88.2k"* ]] || false
  [[ "$BL_OUTPUT" == *"61.0k"* ]] || false
  [ -z "$(ls -A "$BOTTOMLINE_CACHE_DIR")" ]
}

@test "agy: cost is hidden when cost.total_usd is absent (no Claude price fallback)" {
  local json='{
    "product": "antigravity",
    "model": {"display_name": "Gemini 4 Argon (Medium)"},
    "context_window": {"total_input_tokens": 500000, "total_output_tokens": 100000}
  }'
  bl_run "$json" "$(_only cost)"
  stripped=$(printf '%s' "$BL_OUTPUT" | tr -d ' \n')
  [ -z "$stripped" ]
}

# ---------------------------------------------------------------------------
# Quota mapping
# ---------------------------------------------------------------------------

@test "agy: hourly quota bucket maps to usage_5h and ignores disabled buckets" {
  local json='{
    "product": "antigravity",
    "quota": {
      "disabled-5h": {"remaining_fraction": 0.1, "reset_in_seconds": 3600, "disabled": true},
      "gemini-5h": {"remaining_fraction": 0.25, "reset_in_seconds": 7200},
      "gemini-weekly": {"remaining_fraction": 0.80, "reset_in_seconds": 86400}
    }
  }'
  bl_run "$json" "$(_only usage_5h,usage_7d)"
  [[ "$BL_OUTPUT" == *"75%"* ]] || false
  [[ "$BL_OUTPUT" == *"2h0m"* ]] || false
  [[ "$BL_OUTPUT" == *"20%"* ]] || false
  [[ "$BL_OUTPUT" == *"1d0h"* ]] || false
}

@test "agy: selects gemini quota buckets for Gemini models when 3p buckets are also present" {
  local json='{
    "product": "antigravity",
    "model": {"id": "Gemini 4 Neon (Medium)", "display_name": "Gemini 4 Neon (Medium)"},
    "quota": {
      "3p-5h": {"remaining_fraction": 1, "reset_time": "1970-01-01T00:00:00Z", "reset_in_seconds": 0},
      "3p-weekly": {"remaining_fraction": 1, "reset_time": "1970-01-01T00:00:00Z", "reset_in_seconds": 0},
      "gemini-5h": {"remaining_fraction": 0.91580063, "reset_time": "2026-12-08T03:51:31Z", "reset_in_seconds": 13255},
      "gemini-weekly": {"remaining_fraction": 0.591952, "reset_time": "2026-12-13T15:04:52Z", "reset_in_seconds": 485656}
    }
  }'
  bl_run "$json" "$(_only usage_5h,usage_7d)"
  [[ "$BL_OUTPUT" == *"8%"* ]] || false
  [[ "$BL_OUTPUT" == *"3h40m"* ]] || false
  [[ "$BL_OUTPUT" == *"41%"* ]] || false
  [[ "$BL_OUTPUT" == *"5d14h"* ]] || false
}

@test "agy: selects 3p quota buckets for non-Gemini models when both pools are present" {
  local json='{
    "product": "antigravity",
    "model": {"id": "Claude Opus 4.6", "display_name": "Claude Opus 4.6"},
    "quota": {
      "3p-5h": {"remaining_fraction": 0.60, "reset_in_seconds": 3600},
      "3p-weekly": {"remaining_fraction": 0.25, "reset_in_seconds": 172800},
      "gemini-5h": {"remaining_fraction": 1, "reset_in_seconds": 0},
      "gemini-weekly": {"remaining_fraction": 1, "reset_in_seconds": 0}
    }
  }'
  bl_run "$json" "$(_only usage_5h,usage_7d)"
  [[ "$BL_OUTPUT" == *"40%"* ]] || false
  [[ "$BL_OUTPUT" == *"1h0m"* ]] || false
  [[ "$BL_OUTPUT" == *"75%"* ]] || false
  [[ "$BL_OUTPUT" == *"2d0h"* ]] || false
}

# ---------------------------------------------------------------------------
# Config, theme, and bar script resolution
# ---------------------------------------------------------------------------

@test "agy: user config in ~/.gemini/antigravity-cli/bottomline.json shadows ~/.claude/bottomline.json" {
  mkdir -p "$FAKE_HOME/.gemini/antigravity-cli"
  printf '%s' '{"segments":{"enabled":["effort"]}}' > "$FAKE_HOME/.gemini/antigravity-cli/bottomline.json"
  bl_run '{"product":"antigravity","model":{"display_name":"Gemini 4","effort":"high"}}' '{"segments":{"enabled":["model"]}}'
  [[ "$BL_OUTPUT" == *"high"* ]] || false
  [[ "$BL_OUTPUT" != *"Gemini 4"* ]] || false
}

@test "agy: user config falls back to ~/.claude/bottomline.json when agy config is absent" {
  bl_run '{"product":"antigravity","model":{"display_name":"Gemini 4","effort":"high"}}' '{"segments":{"enabled":["model"]}}'
  [[ "$BL_OUTPUT" == *"Gemini 4"* ]] || false
  [[ "$BL_OUTPUT" != *"high"* ]] || false
}

@test "agy: project config in .agents/bottomline.json shadows .claude/bottomline.json" {
  local proj="$FAKE_HOME/proj"
  mkdir -p "$proj/.agents" "$proj/.claude"
  printf '%s' '{"segments":{"enabled":["effort"]}}' > "$proj/.agents/bottomline.json"
  printf '%s' '{"segments":{"enabled":["model"]}}'  > "$proj/.claude/bottomline.json"

  local json; json=$(jq -n --arg d "$proj" '{product:"antigravity",workspace:{current_dir:$d},model:{display_name:"Gemini 4",effort:"high"}}')
  bl_run "$json"

  [[ "$BL_OUTPUT" == *"high"* ]] || false
  [[ "$BL_OUTPUT" != *"Gemini 4"* ]] || false
}

@test "agy: malformed quota values do not break rendering of other segments" {
  local json='{
    "product": "antigravity",
    "model": {"display_name": "Gemini 4"},
    "quota": "none"
  }'
  bl_run "$json" "$(_only model,usage_7d)"
  [[ "$BL_OUTPUT" == *"Gemini 4"* ]] || false

  json='{
    "product": "antigravity",
    "model": {"display_name": "Gemini 4"},
    "quota": {"meta": "v1", "bad": {"remaining_fraction": "0.5"}}
  }'
  bl_run "$json" "$(_only model,usage_7d)"
  [[ "$BL_OUTPUT" == *"Gemini 4"* ]] || false
}

@test "agy: float reset_in_seconds is floored for reset countdown" {
  local json='{
    "product": "antigravity",
    "quota": {
      "gemini-5h": {"remaining_fraction": 0.5, "reset_in_seconds": 7200.9}
    }
  }'
  bl_run "$json" "$(_only usage_5h)"
  [[ "$BL_OUTPUT" == *"50%"* ]] || false
  [[ "$BL_OUTPUT" == *"2h0m"* ]] || false
}

@test "claude regression: ignores agy config paths and quota when product is absent" {
  local proj="$FAKE_HOME/proj"
  mkdir -p "$FAKE_HOME/.gemini/antigravity-cli" "$proj/.agents" "$proj/.claude"
  printf '%s' '{"segments":{"enabled":["effort"]}}' > "$FAKE_HOME/.gemini/antigravity-cli/bottomline.json"
  printf '%s' '{"segments":{"enabled":["effort"]}}' > "$proj/.agents/bottomline.json"
  printf '%s' '{"segments":{"enabled":["model","usage_7d"]}}' > "$proj/.claude/bottomline.json"

  local json; json=$(jq -n --arg d "$proj" '{workspace:{current_dir:$d},model:{display_name:"Opus"},effort:{level:"high"},quota:{"gemini-weekly":{"remaining_fraction":0.5,"reset_in_seconds":86400}}}')
  bl_run "$json"

  [[ "$BL_OUTPUT" == *"Opus"* ]] || false
  [[ "$BL_OUTPUT" != *"high"* ]] || false
  [[ "$BL_OUTPUT" != *"50%"* ]] || false
}

@test "agy: custom bar in ~/.gemini/antigravity-cli/bottomline/bars/ shadows ~/.claude/bottomline/bars/" {
  mkdir -p "$FAKE_HOME/.gemini/antigravity-cli/bottomline/bars" "$FAKE_HOME/.claude/bottomline/bars"
  printf '#!/usr/bin/env bash\nprintf "agy-bar"\n'    > "$FAKE_HOME/.gemini/antigravity-cli/bottomline/bars/custom.sh"
  printf '#!/usr/bin/env bash\nprintf "claude-bar"\n' > "$FAKE_HOME/.claude/bottomline/bars/custom.sh"

  bl_run '{"product":"antigravity"}' '{"segments":{"enabled":[]},"bars":[{"script":"custom"}]}'
  [[ "$BL_OUTPUT" == *"agy-bar"* ]] || false
  [[ "$BL_OUTPUT" != *"claude-bar"* ]] || false
}

@test "agy: project bar and theme in .agents/bottomline/ shadow .claude/bottomline/" {
  local proj="$FAKE_HOME/proj"
  mkdir -p "$proj/.agents/bottomline/bars" "$proj/.claude/bottomline/bars" \
           "$proj/.agents/bottomline/themes" "$proj/.claude/bottomline/themes"
  printf '#!/usr/bin/env bash\nprintf "proj-agy-bar"\n'    > "$proj/.agents/bottomline/bars/pbar.sh"
  printf '#!/usr/bin/env bash\nprintf "proj-claude-bar"\n' > "$proj/.claude/bottomline/bars/pbar.sh"
  printf '%s' '{"colors":{"text":"#0a141e"}}' > "$proj/.agents/bottomline/themes/ptheme.json"
  printf '%s' '{"colors":{"text":"#323c46"}}' > "$proj/.claude/bottomline/themes/ptheme.json"

  local json; json=$(jq -n --arg d "$proj" '{product:"antigravity",workspace:{current_dir:$d},model:{display_name:"Gemini 4"}}')
  bl_run "$json" '{"appearance":{"theme":"ptheme"},"segments":{"enabled":["model"]},"bars":[{"script":"pbar"}]}'

  [[ "$BL_OUTPUT" == *"proj-agy-bar"* ]] || false
  [[ "$BL_OUTPUT" != *"proj-claude-bar"* ]] || false
  # #0a141e -> RGB 10;20;30
  [[ "$BL_OUTPUT_RAW" == *"38;2;10;20;30m"* ]] || false
}

@test "agy: custom theme in ~/.gemini/antigravity-cli/bottomline/themes/ shadows ~/.claude/bottomline/themes/" {
  mkdir -p "$FAKE_HOME/.gemini/antigravity-cli/bottomline/themes" "$FAKE_HOME/.claude/bottomline/themes"
  printf '%s' '{"colors":{"text":"#112233"}}' > "$FAKE_HOME/.gemini/antigravity-cli/bottomline/themes/mytheme.json"
  printf '%s' '{"colors":{"text":"#445566"}}' > "$FAKE_HOME/.claude/bottomline/themes/mytheme.json"

  bl_run '{"product":"antigravity","model":{"display_name":"Gemini 4"}}' '{"appearance":{"theme":"mytheme"},"segments":{"enabled":["model"]}}'
  # #112233 -> RGB 17;34;51
  [[ "$BL_OUTPUT_RAW" == *"38;2;17;34;51m"* ]] || false
}
