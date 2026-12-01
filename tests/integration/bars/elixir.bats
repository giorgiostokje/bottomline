#!/usr/bin/env bats
# Integration tests for the elixir bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "elixir: exits silently when no mix.exs" {
  bar_run elixir "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "elixir: renders Elixir version from mix.exs" {
  cat > "$FAKE_PROJ/mix.exs" <<'EOF'
defmodule MyApp.MixProject do
  use Mix.Project
  def project do
    [app: :my_app, version: "0.1.0", elixir: "~> 1.14"]
  end
end
EOF
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Elixir"* ]] || false
  [[ "$BAR_OUTPUT" == *"1.14"* ]] || false
}

@test "elixir: renders Phoenix from mix.lock" {
  printf 'defmodule M do\n  def project, do: [elixir: "~> 1.14"]\nend\n' \
    > "$FAKE_PROJ/mix.exs"
  printf '%s\n' \
    '%{"phoenix": {:hex, :phoenix, "1.7.10", "abc", [:mix], [], "hexpm", "def"}}' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  # The version is checked in "renders the Phoenix version from mix.lock".
  [[ "$BAR_OUTPUT" == *"Phoenix"* ]] || false
}

@test "elixir: no Phoenix segment when mix.lock absent" {
  printf 'defmodule M do\n  def project, do: [elixir: "~> 1.14"]\nend\n' \
    > "$FAKE_PROJ/mix.exs"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Phoenix"* ]] || false
}

@test "elixir: renders LiveView when in mix.lock" {
  printf 'defmodule X.MixProject do\n  def project, do: []\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "phoenix_live_view": {:hex, :phoenix_live_view, "1.0.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"LiveView"* ]] || false
}

@test "elixir: renders Ecto when ecto_sql in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "ecto_sql": {:hex, :ecto_sql, "3.11.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Ecto"* ]] || false
}

@test "elixir: renders Oban when in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "oban": {:hex, :oban, "2.17.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Oban"* ]] || false
}

@test "elixir: renders ExUnit when test/ exists" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  mkdir -p "$FAKE_PROJ/test"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ExUnit"* ]] || false
}

@test "elixir: renders Credo when in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "credo": {:hex, :credo, "1.7.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Credo"* ]] || false
}

@test "elixir: renders Dialyxir when in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "dialyxir": {:hex, :dialyxir, "1.4.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Dialyxir"* ]] || false
}

@test "elixir: renders Ash when in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "ash": {:hex, :ash, "3.0.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Ash"* ]] || false
}

@test "elixir: renders Ash and Phoenix together" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "phoenix": {:hex, :phoenix, "1.7.10", "abc", [:mix], [], "hexpm", "def"},\n  "ash": {:hex, :ash, "3.0.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Phoenix"* ]] || false
  [[ "$BAR_OUTPUT" == *"Ash"* ]] || false
}

@test "elixir: renders Absinthe when in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "absinthe": {:hex, :absinthe, "1.7.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Absinthe"* ]] || false
}

@test "elixir: renders Broadway when in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "broadway": {:hex, :broadway, "1.0.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Broadway"* ]] || false
}

@test "elixir: renders Req when in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "req": {:hex, :req, "0.5.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Req"* ]] || false
}

@test "elixir: Ash appears in slot 3 before slot-4 LiveView" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "ash": {:hex, :ash, "3.0.0", "abc", [:mix], [], "hexpm", "def"},\n  "phoenix_live_view": {:hex, :phoenix_live_view, "1.0.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Ash"* ]] || false
  [[ "$BAR_OUTPUT" == *"LiveView"* ]] || false
  ash_pos=$(echo "$BAR_OUTPUT" | grep -bo "Ash" | head -1 | cut -d: -f1)
  lv_pos=$(echo "$BAR_OUTPUT" | grep -bo "LiveView" | head -1 | cut -d: -f1)
  [[ -n "$ash_pos" && -n "$lv_pos" && "$ash_pos" -lt "$lv_pos" ]] || false
}

# ── Slot 1: Erlang/OTP ───────────────────────────────────────────────────────

@test "elixir: renders OTP version from .tool-versions erlang line" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf 'erlang 27.1.2\nelixir 1.17.3-otp-27\n' > "$FAKE_PROJ/.tool-versions"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"OTP 27.1.2"* ]] || false
}

@test "elixir: renders OTP version from mise.toml [tools]" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '[env]\nerlang = "1.0"\n\n[tools]\nelixir = "1.17"\nerlang = "26.2.5"\n' > "$FAKE_PROJ/mise.toml"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"OTP 26.2.5"* ]] || false
  [[ "$BAR_OUTPUT" != *"OTP 1.0"* ]] || false
}

@test "elixir: .tool-versions erlang wins over mise.toml" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf 'erlang 27.0\n' > "$FAKE_PROJ/.tool-versions"
  printf '[tools]\nerlang = "26.2.5"\n' > "$FAKE_PROJ/mise.toml"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"OTP 27.0"* ]] || false
  [[ "$BAR_OUTPUT" != *"26.2.5"* ]] || false
}

@test "elixir: skips a non-version erlang entry and falls back to mise.toml" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf 'erlang system\n' > "$FAKE_PROJ/.tool-versions"
  printf '[tools]\nerlang = "26.2.5"\n' > "$FAKE_PROJ/mise.toml"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"OTP 26.2.5"* ]] || false
  [[ "$BAR_OUTPUT" != *"system"* ]] || false
}

@test "elixir: OTP segment sits right after the Elixir runtime, before Phoenix" {
  printf 'defmodule M do\n  def project, do: [elixir: "~> 1.17"]\nend\n' > "$FAKE_PROJ/mix.exs"
  printf 'erlang 27.1.2\n' > "$FAKE_PROJ/.tool-versions"
  printf '%%{\n  "phoenix": {:hex, :phoenix, "1.7.14", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  local elixir otp phoenix
  elixir=${BAR_OUTPUT%%Elixir*}
  otp=${BAR_OUTPUT%%OTP*}
  phoenix=${BAR_OUTPUT%%Phoenix*}
  [[ "$BAR_OUTPUT" == *"OTP"* ]] || false
  [[ ${#elixir} -lt ${#otp} ]] || false
  [[ ${#otp} -lt ${#phoenix} ]] || false
}

# ── Slot 3: Nerves ───────────────────────────────────────────────────────────

@test "elixir: renders Nerves when in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "nerves": {:hex, :nerves, "1.11.2", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Nerves"* ]] || false
  [[ "$BAR_OUTPUT" == *"1.11.2"* ]] || false
}

@test "elixir: renders Nerves from mix.exs deps without mix.lock" {
  printf 'defmodule X.MixProject do\n  defp deps, do: [{:nerves, "~> 1.10", runtime: false}]\nend\n' > "$FAKE_PROJ/mix.exs"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Nerves"* ]] || false
}

@test "elixir: Nerves system packages alone do not render Nerves, Sobelow does" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "nerves_system_rpi4": {:hex, :nerves_system_rpi4, "1.24.0", "abc", [:mix], [], "hexpm", "def"},\n  "sobelow": {:hex, :sobelow, "0.13.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Sobelow"* ]] || false
  [[ "$BAR_OUTPUT" != *"Nerves"* ]] || false
}

@test "elixir: Nerves appears in slot 3 before slot-4 Ecto" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "ecto_sql": {:hex, :ecto_sql, "3.11.0", "abc", [:mix], [], "hexpm", "def"},\n  "nerves": {:hex, :nerves, "1.11.2", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  local nerves ecto
  nerves=${BAR_OUTPUT%%Nerves*}
  ecto=${BAR_OUTPUT%%Ecto*}
  [[ "$BAR_OUTPUT" == *"Nerves"* ]] || false
  [[ ${#nerves} -lt ${#ecto} ]] || false
}

# ── Slot 6: Sobelow, Styler ──────────────────────────────────────────────────

@test "elixir: renders Sobelow when in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "sobelow": {:hex, :sobelow, "0.13.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Sobelow"* ]] || false
  [[ "$BAR_OUTPUT" == *"0.13.0"* ]] || false
}

@test "elixir: renders Styler when in mix.lock" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "styler": {:hex, :styler, "1.1.2", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Styler"* ]] || false
  [[ "$BAR_OUTPUT" == *"1.1.2"* ]] || false
}

@test "elixir: renders Sobelow and Styler from mix.exs deps without mix.lock" {
  printf 'defmodule X.MixProject do\n  defp deps, do: [{:sobelow, "~> 0.13", only: :dev}, {:styler, "~> 1.1", only: :dev}]\nend\n' > "$FAKE_PROJ/mix.exs"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Sobelow"* ]] || false
  [[ "$BAR_OUTPUT" == *"Styler"* ]] || false
}

@test "elixir: slot-6 static analysis order: Credo → Dialyxir → Sobelow → Styler, after ExUnit" {
  printf 'defmodule X.MixProject do\nend\n' > "$FAKE_PROJ/mix.exs"
  mkdir -p "$FAKE_PROJ/test"
  printf '%%{\n  "styler": {:hex, :styler, "1.1.2", "abc", [:mix], [], "hexpm", "def"},\n  "sobelow": {:hex, :sobelow, "0.13.0", "abc", [:mix], [], "hexpm", "def"},\n  "dialyxir": {:hex, :dialyxir, "1.4.0", "abc", [:mix], [], "hexpm", "def"},\n  "credo": {:hex, :credo, "1.7.0", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  local exunit credo dialyxir sobelow styler
  exunit=${BAR_OUTPUT%%ExUnit*}
  credo=${BAR_OUTPUT%%Credo*}
  dialyxir=${BAR_OUTPUT%%Dialyxir*}
  sobelow=${BAR_OUTPUT%%Sobelow*}
  styler=${BAR_OUTPUT%%Styler*}
  [[ "$BAR_OUTPUT" == *"Styler"* ]] || false
  [[ ${#exunit} -lt ${#credo} ]] || false
  [[ ${#credo} -lt ${#dialyxir} ]] || false
  [[ ${#dialyxir} -lt ${#sobelow} ]] || false
  [[ ${#sobelow} -lt ${#styler} ]] || false
}

@test "elixir: renders the Phoenix version from mix.lock" {
  printf 'defmodule M do\n  def project, do: [elixir: "~> 1.14"]\nend\n' \
    > "$FAKE_PROJ/mix.exs"
  printf '%%{\n  "phoenix": {:hex, :phoenix, "1.7.10", "abc", [:mix], [{:plug, "~> 1.14", [hex: :plug, repo: "hexpm", optional: false]}], "hexpm", "def"},\n  "phoenix_html": {:hex, :phoenix_html, "4.1.1", "abc", [:mix], [], "hexpm", "def"},\n}\n' \
    > "$FAKE_PROJ/mix.lock"
  bar_run elixir "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Phoenix v1.7.10"* ]] || false
  [[ "$BAR_OUTPUT" != *"4.1.1"* ]] || false
}
