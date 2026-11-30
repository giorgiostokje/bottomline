#!/usr/bin/env bats
# Integration tests for the ruby bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "ruby: exits silently when no Gemfile" {
  bar_run ruby "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "ruby: renders Ruby from .ruby-version" {
  printf '3.3.0\n' > "$FAKE_PROJ/.ruby-version"
  printf "source 'https://rubygems.org'\n" > "$FAKE_PROJ/Gemfile"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Ruby"* ]] || false
  [[ "$BAR_OUTPUT" == *"3.3.0"* ]] || false
}

@test "ruby: renders Rails when Gemfile lists gem rails" {
  printf "source 'https://rubygems.org'\ngem 'rails', '~> 7.1'\n" > "$FAKE_PROJ/Gemfile"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails"* ]] || false
}

@test "ruby: renders Rails version from Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails', '~> 7.1'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    rails (7.1.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"7.1.3"* ]] || false
}

@test "ruby: renders RSpec when in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    rspec (3.13.0)\n    rspec-rails (6.1.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"RSpec"* ]] || false
}

@test "ruby: renders Minitest when in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    minitest (5.21.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Minitest"* ]] || false
}

@test "ruby: renders Sidekiq when in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    sidekiq (7.2.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Sidekiq"* ]] || false
}

@test "ruby: renders Devise when in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    devise (4.9.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Devise"* ]] || false
}

@test "ruby: renders RuboCop when in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    rubocop (1.60.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"RuboCop"* ]] || false
}

@test "ruby: renders RuboCop when .rubocop.yml present" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'AllCops:\n  TargetRubyVersion: 3.2\n' > "$FAKE_PROJ/.rubocop.yml"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"RuboCop"* ]] || false
}

@test "ruby: renders factory_bot when factory_bot_rails in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    factory_bot_rails (6.4.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"factory_bot"* ]] || false
}

@test "ruby: renders factory_bot when factory_bot in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    factory_bot (6.4.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"factory_bot"* ]] || false
}

@test "ruby: renders Sorbet when sorbet-runtime in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    sorbet-runtime (0.5.11123)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Sorbet"* ]] || false
}

@test "ruby: renders Sorbet when sorbet in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    sorbet (0.5.11123)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Sorbet"* ]] || false
}

@test "ruby: Sorbet appears before RuboCop" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    sorbet-runtime (0.5.11123)\n    rubocop (1.60.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  sorbet_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Sorbet' | head -1 | cut -d: -f1)
  rubocop_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'RuboCop' | head -1 | cut -d: -f1)
  [[ -n "$sorbet_pos" && -n "$rubocop_pos" && "$sorbet_pos" -lt "$rubocop_pos" ]] || false
}

@test "ruby: renders Brakeman when in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    brakeman (6.1.2)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Brakeman"* ]] || false
}

@test "ruby: renders Brakeman when gem brakeman in Gemfile" {
  printf "source 'https://rubygems.org'\ngem 'brakeman'\n" > "$FAKE_PROJ/Gemfile"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Brakeman"* ]] || false
}

@test "ruby: Brakeman appears after RuboCop" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    rubocop (1.60.0)\n    brakeman (6.1.2)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  rubocop_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'RuboCop' | head -1 | cut -d: -f1)
  brakeman_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Brakeman' | head -1 | cut -d: -f1)
  [[ -n "$rubocop_pos" && -n "$brakeman_pos" && "$rubocop_pos" -lt "$brakeman_pos" ]] || false
}

@test "ruby: renders Rake when Rakefile present" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'task default: :test\n' > "$FAKE_PROJ/Rakefile"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rake"* ]] || false
}

@test "ruby: Rake appears at end of tooling slot" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  remote: https://rubygems.org/\n  specs:\n    rubocop (1.60.0)\n    sidekiq (7.2.0)\n    devise (4.9.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  printf 'task default: :test\n' > "$FAKE_PROJ/Rakefile"
  bar_run ruby "$FAKE_PROJ"
  rake_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Rake' | head -1 | cut -d: -f1)
  devise_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Devise' | head -1 | cut -d: -f1)
  [[ -n "$rake_pos" && -n "$devise_pos" && "$rake_pos" -gt "$devise_pos" ]] || false
}

# ── Bundler (slot 2) ──────────────────────────────────────────────────────────

@test "ruby: renders Bundler version from BUNDLED WITH" {
  printf "source 'https://rubygems.org'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    rake (13.1.0)\n\nBUNDLED WITH\n   2.5.6\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Bundler v2.5.6"* ]] || false
}


@test "ruby: Bundler appears between Ruby and Rails" {
  printf '3.3.0\n' > "$FAKE_PROJ/.ruby-version"
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    rails (7.1.3)\n\nBUNDLED WITH\n   2.5.6\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Ruby v3.3.0 | Bundler v2.5.6 | Rails v7.1.3"* ]] || false
}

@test "ruby: gem version ignores dependency lines of other gems" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    importmap-rails (2.0.1)\n      rails (>= 6.0)\n    rails (7.1.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails v7.1.3"* ]] || false
}

# ── Add-ons (slot 4) ──────────────────────────────────────────────────────────

@test "ruby: renders Hotwire when turbo-rails in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    turbo-rails (2.0.5)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Hotwire"* ]] || false
}

@test "ruby: renders one Hotwire segment for turbo-rails and stimulus-rails" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    stimulus-rails (1.3.3)\n    turbo-rails (2.0.5)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  count=$(printf '%s' "$BAR_OUTPUT" | grep -o 'Hotwire' | wc -l | tr -d ' ')
  [ "$count" -eq 1 ]
}

@test "ruby: renders Hotwire when only stimulus-rails in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    stimulus-rails (1.3.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Hotwire"* ]] || false
}


@test "ruby: renders ViewComponent version from Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    view_component (3.12.1)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ViewComponent v3.12.1"* ]] || false
}

@test "ruby: renders GraphQL version when graphql gem in Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    graphql (2.3.1)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"GraphQL v2.3.1"* ]] || false
}

@test "ruby: renders Pundit version from Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    pundit (2.3.2)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pundit v2.3.2"* ]] || false
}

@test "ruby: add-ons sit between framework and testing in order" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    graphql (2.3.1)\n    pundit (2.3.2)\n    rails (7.1.3)\n    rspec (3.13.0)\n    turbo-rails (2.0.5)\n    view_component (3.12.1)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails v7.1.3 | Hotwire | ViewComponent v3.12.1 | GraphQL v2.3.1 | Pundit v2.3.2 | RSpec"* ]] || false
}

# ── Static analysis (slot 6) ──────────────────────────────────────────────────

@test "ruby: renders Standard version from Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    standard (1.37.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Standard v1.37.0"* ]] || false
}

@test "ruby: renders Standard when .standard.yml present" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'ruby_version: 3.3\n' > "$FAKE_PROJ/.standard.yml"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Standard"* ]] || false
}

@test "ruby: Standard suppresses RuboCop" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    rubocop (1.64.1)\n    standard (1.37.0)\n      rubocop (~> 1.64.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Standard"* ]] || false
  [[ "$BAR_OUTPUT" != *"RuboCop"* ]] || false
}

@test "ruby: renders erb_lint version from Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    erb_lint (0.5.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"erb_lint v0.5.0"* ]] || false
}

@test "ruby: renders erb_lint when .erb-lint.yml present" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'linters: {}\n' > "$FAKE_PROJ/.erb-lint.yml"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"erb_lint"* ]] || false
}

@test "ruby: static analysis order is Sorbet, RuboCop, erb_lint, Brakeman" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    brakeman (6.1.2)\n    erb_lint (0.5.0)\n    rubocop (1.64.1)\n    sorbet-runtime (0.5.11123)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Sorbet v0.5.11123 | RuboCop v1.64.1 | erb_lint v0.5.0 | Brakeman v6.1.2"* ]] || false
}

# ── Service packages (slot 6) ─────────────────────────────────────────────────

@test "ruby: renders Solid Queue version from Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    solid_queue (1.1.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Solid Queue v1.1.0"* ]] || false
}

@test "ruby: renders GoodJob version from Gemfile.lock" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    good_job (4.1.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"GoodJob v4.1.0"* ]] || false
}

@test "ruby: job backends follow static analysis and precede Devise" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    brakeman (6.1.2)\n    devise (4.9.0)\n    good_job (4.1.0)\n    sidekiq (7.2.0)\n    solid_queue (1.1.0)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Brakeman v6.1.2 | Sidekiq v7.2.0 | Solid Queue v1.1.0 | GoodJob v4.1.0 | Devise v4.9.0"* ]] || false
}

# ── Spec lines only: a gem that is only another gem's dependency is not shown ─

@test "ruby: no RSpec when it is only a dependency of another gem" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    rspec-rails (6.1.0)\n      rspec-core (~> 3.13)\n    rails (7.1.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails v7.1.3"* ]] || false
  [[ "$BAR_OUTPUT" != *"RSpec"* ]] || false
}

@test "ruby: no Minitest when it is only a dependency of another gem" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    activesupport (7.1.3)\n      minitest (>= 5.1)\n    rails (7.1.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails v7.1.3"* ]] || false
  [[ "$BAR_OUTPUT" != *"Minitest"* ]] || false
}

@test "ruby: no factory_bot when it is only a dependency of another gem" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    factory_bot_instrumentation (1.0.0)\n      factory_bot (~> 6.4)\n    rails (7.1.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails v7.1.3"* ]] || false
  [[ "$BAR_OUTPUT" != *"factory_bot"* ]] || false
}

@test "ruby: no Sorbet when it is only a dependency of another gem" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    tapioca (0.13.0)\n      sorbet-runtime (>= 0.5)\n    rails (7.1.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails v7.1.3"* ]] || false
  [[ "$BAR_OUTPUT" != *"Sorbet"* ]] || false
}

@test "ruby: no Sidekiq when it is only a dependency of another gem" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    sidekiq-cron (1.12.0)\n      sidekiq (>= 6)\n    rails (7.1.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails v7.1.3"* ]] || false
  [[ "$BAR_OUTPUT" != *"Sidekiq"* ]] || false
}

@test "ruby: no Devise when it is only a dependency of another gem" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    devise-jwt (0.11.0)\n      devise (~> 4.0)\n    rails (7.1.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails v7.1.3"* ]] || false
  [[ "$BAR_OUTPUT" != *"Devise"* ]] || false
}

@test "ruby: no Brakeman when it is only a dependency of another gem" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    rails_best_practices (1.23.0)\n      brakeman (>= 6)\n    rails (7.1.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails v7.1.3"* ]] || false
  [[ "$BAR_OUTPUT" != *"Brakeman"* ]] || false
}

@test "ruby: no RuboCop when it is only a dependency of another gem" {
  printf "source 'https://rubygems.org'\ngem 'rails'\n" > "$FAKE_PROJ/Gemfile"
  printf 'GEM\n  specs:\n    rubocop-rails (2.24.0)\n      rubocop (>= 1.33.0)\n    rails (7.1.3)\n' > "$FAKE_PROJ/Gemfile.lock"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rails v7.1.3"* ]] || false
  [[ "$BAR_OUTPUT" != *"RuboCop"* ]] || false
}

@test "ruby: an ESC sequence in .ruby-version is not rendered (bl_seg)" {
  printf "source 'https://rubygems.org'\n" > "$FAKE_PROJ/Gemfile"
  printf '3.3.0\033]52;c;SGVsbG8=\007\033[2J\n' > "$FAKE_PROJ/.ruby-version"
  bar_run ruby "$FAKE_PROJ"
  [[ "$BAR_OUTPUT_RAW" != *$'\e]52'* ]] || false
  [[ "$BAR_OUTPUT_RAW" != *$'\e[2J'* ]] || false
  [[ "$BAR_OUTPUT_RAW" != *$'\a'* ]] || false
  [[ "$BAR_OUTPUT" == *"Ruby v3.3.0]52;c;SGVsbG8=[2J"* ]] || false
}

# ── BOTTOMLINE_SIGNAL_DIR: config files beside a Gemfile in a subdirectory ───

@test "ruby: renders RuboCop from .rubocop.yml in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/app"
  printf "source 'https://rubygems.org'\n" > "$FAKE_PROJ/app/Gemfile"
  printf 'AllCops:\n  TargetRubyVersion: 3.2\n' > "$FAKE_PROJ/app/.rubocop.yml"
  bar_run ruby "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/app"
  [[ "$BAR_OUTPUT" == *"RuboCop"* ]] || false
}

@test "ruby: renders Standard from .standard.yml in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/app"
  printf "source 'https://rubygems.org'\n" > "$FAKE_PROJ/app/Gemfile"
  printf 'ruby_version: 3.3\n' > "$FAKE_PROJ/app/.standard.yml"
  bar_run ruby "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/app"
  [[ "$BAR_OUTPUT" == *"Standard"* ]] || false
}

@test "ruby: renders erb_lint from .erb_lint.yml in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/app"
  printf "source 'https://rubygems.org'\n" > "$FAKE_PROJ/app/Gemfile"
  printf 'linters: {}\n' > "$FAKE_PROJ/app/.erb_lint.yml"
  bar_run ruby "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/app"
  [[ "$BAR_OUTPUT" == *"erb_lint"* ]] || false
}

@test "ruby: still renders RuboCop from a project-root .rubocop.yml with a SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/app"
  printf "source 'https://rubygems.org'\n" > "$FAKE_PROJ/app/Gemfile"
  printf 'AllCops:\n  TargetRubyVersion: 3.2\n' > "$FAKE_PROJ/.rubocop.yml"
  bar_run ruby "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/app"
  [[ "$BAR_OUTPUT" == *"RuboCop"* ]] || false
}
