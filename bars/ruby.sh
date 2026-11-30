#!/usr/bin/env bash
# Bottomline bar: Ruby ecosystem bar
# Only renders when the project contains a Gemfile.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0
SIGNAL_DIR="${BOTTOMLINE_SIGNAL_DIR:-$PROJ}"

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

bl_bar_init ruby "#f5d0d0" "#e05060" '["#1e0505","#350c0c"]' "$SIGNAL_DIR/Gemfile" "$SIGNAL_DIR/Gemfile.lock"

[[ ! -f "$SIGNAL_DIR/Gemfile" ]] && exit 0

bl_icon_set IC_RUBY    $'\xee\x9e\x91' '💎'  # U+E791  nf-dev-ruby
bl_icon_set IC_RAILS   $'\xee\x9c\xbb' '🛤'  # U+E73B  nf-dev-rails
bl_icon_set IC_SINATRA $'\xef\x81\xad' '🎵'  # U+F06D  nf-fa-fire  (Sinatra — keeps it simple)
bl_icon_set IC_HANAMI  $'\xef\x81\xac' '🌸'  # U+F06C  nf-fa-leaf
bl_icon_set IC_TEST    $'\xef\x81\x80' '🧪'  # U+F040  nf-fa-pencil
bl_icon_set IC_QUEUE   $'\xef\x83\xa2' '📨'  # U+F0E2  nf-fa-history
bl_icon_set IC_AUTH    $'\xef\x82\xa3' '🔑'  # U+F0A3  nf-fa-certificate
bl_icon_set IC_LINT    $'\xef\x80\x8c' '✓'   # U+F00C  nf-fa-check
bl_icon_set IC_TYPE    $'\xef\x80\xae' '🔎'  # U+F02E  nf-fa-search (type checker)
bl_icon_set IC_BUILD   $'\xef\x84\xa1' '🔨'  # U+F121  nf-fa-wrench
bl_icon_set IC_PKG     $'\xef\x86\xb2' '📦'  # U+F1B2  nf-fa-cube  (Bundler)
bl_icon_set IC_HOTWIRE $'\xef\x83\xa7' '⚡'  # U+F0E7  nf-fa-bolt
bl_icon_set IC_COMPONENT $'\xef\x84\xae' '🧩'  # U+F12E  nf-fa-puzzle_piece
bl_icon_set IC_GRAPHQL $'\xef\x87\xa0' '🕸'  # U+F1E0  nf-fa-share_alt


# Returns the locked version of a gem from Gemfile.lock.
# Only spec lines (4-space indent) count: a dependency line of another gem
# (6-space indent, e.g. "      turbo-rails (>= 1.0)") holds a requirement,
# not the locked version, and can sort before the gem's own spec line.
gem_version() {
  local gem="$1" lock="$SIGNAL_DIR/Gemfile.lock"
  [[ ! -f "$lock" ]] && return
  awk -v g="$gem" '/^    [^ ]/ && $1==g { match($2,/[0-9][0-9.]*/); if(RSTART) print substr($2,RSTART,RLENGTH); exit }' \
    "$lock" 2>/dev/null
}

# True when Gemfile.lock has a spec line (4-space indent) for the gem.
gem_locked() {
  [[ -f "$SIGNAL_DIR/Gemfile.lock" ]] \
    && grep -Eq "^    $1 \(" "$SIGNAL_DIR/Gemfile.lock" 2>/dev/null
}

# ── Read Ruby version ─────────────────────────────────────────────────────────
ruby_version=''
if [[ -f "$SIGNAL_DIR/.ruby-version" ]]; then
  ruby_version=$(tr -d '[:space:]' < "$SIGNAL_DIR/.ruby-version" | sed 's/^ruby-//')
elif command -v ruby > /dev/null 2>&1; then
  ruby_version=$(ruby -e 'print RUBY_VERSION' 2>/dev/null)
  _ruby_exit=$?
  (( _ruby_exit != 0 )) && bl_log debug ruby "ruby -e 'print RUBY_VERSION' exit=${_ruby_exit}"
fi

# ── Detect framework ──────────────────────────────────────────────────────────
has_rails=false has_sinatra=false has_hanami=false
rails_version='' sinatra_version='' hanami_version=''

if grep -qiE "gem ['\"]rails['\"]" "$SIGNAL_DIR/Gemfile" 2>/dev/null; then
  has_rails=true; rails_version=$(gem_version "rails")
fi
if grep -qiE "gem ['\"]sinatra['\"]" "$SIGNAL_DIR/Gemfile" 2>/dev/null; then
  has_sinatra=true; sinatra_version=$(gem_version "sinatra")
fi
if grep -qiE "gem ['\"]hanami['\"]" "$SIGNAL_DIR/Gemfile" 2>/dev/null; then
  has_hanami=true; hanami_version=$(gem_version "hanami")
fi

# ── Detect testing + add-ons + linter from Gemfile.lock ───────────────────────
lock="$SIGNAL_DIR/Gemfile.lock"
has_rspec=false
has_minitest=false
has_factory_bot=false
has_sidekiq=false
has_devise=false
has_sorbet=false
has_brakeman=false
rubocop_version=''
sorbet_version=''

if [[ -f "$lock" ]]; then
  # Spec lines only (4-space indent): a gem that is just another gem's
  # dependency (6-space indent) is not in use by the project itself.
  grep -Eq '^    rspec(-core)? ' "$lock" 2>/dev/null && has_rspec=true
  grep -Eq '^    minitest ' "$lock" 2>/dev/null && has_minitest=true
  grep -Eq '^    factory_bot(_rails)? ' "$lock" 2>/dev/null && has_factory_bot=true
  grep -Eq '^    sorbet(-runtime)? ' "$lock" 2>/dev/null && has_sorbet=true
  grep -Eq '^    sidekiq ' "$lock" 2>/dev/null && has_sidekiq=true
  grep -Eq '^    devise ' "$lock" 2>/dev/null && has_devise=true
  grep -Eq '^    brakeman ' "$lock" 2>/dev/null && has_brakeman=true
  rubocop_version=$(awk '/^    rubocop \(/{gsub(/[()]/,"",$2); print $2; exit}' "$lock" 2>/dev/null)
fi

grep -qiE "gem ['\"]brakeman['\"]" "$SIGNAL_DIR/Gemfile" 2>/dev/null && has_brakeman=true

has_rake=false
[[ -f "$SIGNAL_DIR/Rakefile" ]] && has_rake=true

# A linter config file sits beside the Gemfile (SIGNAL_DIR, which differs from
# PROJ when the Gemfile is in a subdirectory) or at the project root.
ruby_config() { [[ -f "$SIGNAL_DIR/$1" || -f "$PROJ/$1" ]]; }

# RuboCop can also be detected via config file alone
[[ -z "$rubocop_version" ]] && ruby_config .rubocop.yml && rubocop_version='present'

# ── Bundler (slot 2): version from the BUNDLED WITH section of Gemfile.lock ──
bundler_version=''
[[ -f "$lock" ]] && bundler_version=$(awk '/^BUNDLED WITH/ { getline; gsub(/[[:space:]]/, ""); print; exit }' "$lock" 2>/dev/null)

# ── Add-ons (slot 4) ──────────────────────────────────────────────────────────
# Hotwire: turbo-rails and/or stimulus-rails render as one segment, no version
# (two gems with independent versions).
has_hotwire=false
{ gem_locked turbo-rails || gem_locked stimulus-rails; } && has_hotwire=true
view_component_version=''; has_view_component=false
gem_locked view_component && { has_view_component=true; view_component_version=$(gem_version view_component); }
graphql_version=''; has_graphql=false
gem_locked graphql && { has_graphql=true; graphql_version=$(gem_version graphql); }
pundit_version=''; has_pundit=false
gem_locked pundit && { has_pundit=true; pundit_version=$(gem_version pundit); }

# ── Static analysis (slot 6): Standard, erb_lint ───────────────────────────────
# Standard wraps RuboCop (and locks it as a dependency): Standard → no RuboCop.
has_standard=false; standard_version=''
if gem_locked standard; then
  has_standard=true; standard_version=$(gem_version standard)
elif ruby_config .standard.yml; then
  has_standard=true
fi
has_erb_lint=false; erb_lint_version=''
if gem_locked erb_lint; then
  has_erb_lint=true; erb_lint_version=$(gem_version erb_lint)
elif ruby_config .erb-lint.yml || ruby_config .erb_lint.yml; then
  has_erb_lint=true
fi

# ── Service packages (slot 6): job backends beside Sidekiq ────────────────────
has_solid_queue=false; solid_queue_version=''
gem_locked solid_queue && { has_solid_queue=true; solid_queue_version=$(gem_version solid_queue); }
has_good_job=false; good_job_version=''
gem_locked good_job && { has_good_job=true; good_job_version=$(gem_version good_job); }

# ── Version detection for add-ons ──────────────────────────────────────────────
sidekiq_version=''
devise_version=''
brakeman_version=''
$has_sorbet  && sorbet_version=$(gem_version "sorbet-runtime")
$has_brakeman && brakeman_version=$(gem_version "brakeman")
$has_sidekiq && sidekiq_version=$(gem_version "sidekiq")
$has_devise  && devise_version=$(gem_version "devise")

# ── Ruby runtime ──────────────────────────────────────────────────────────────
bl_version_seg "$IC_RUBY" Ruby "$ruby_version"

# ── Slot 2: Package manager ───────────────────────────────────────────────────
[[ -n "$bundler_version" ]] && bl_seg "$IC_PKG" Bundler "$bundler_version"

# ── Framework ─────────────────────────────────────────────────────────────────
$has_rails   && bl_version_seg "$IC_RAILS" Rails "$rails_version"
$has_sinatra && bl_version_seg "$IC_SINATRA" Sinatra "$sinatra_version"
$has_hanami  && bl_version_seg "$IC_HANAMI" Hanami "$hanami_version"

# Slot 4: Add-ons
$has_hotwire        && bl_seg "$IC_HOTWIRE" Hotwire
$has_view_component && bl_seg "$IC_COMPONENT" ViewComponent "$view_component_version"
$has_graphql        && bl_seg "$IC_GRAPHQL" GraphQL "$graphql_version"
$has_pundit         && bl_seg "$IC_AUTH" Pundit "$pundit_version"

# Slot 5: Testing
$has_rspec       && bl_version_seg "$IC_TEST" RSpec
$has_minitest    && bl_version_seg "$IC_TEST" Minitest
$has_factory_bot && bl_version_seg "$IC_TEST" factory_bot

# Slot 6: Tooling (order: Sorbet → Standard/RuboCop → erb_lint → Brakeman →
# Sidekiq → Solid Queue → GoodJob → Devise → Rake)
$has_sorbet && bl_version_seg "$IC_TYPE" Sorbet "$sorbet_version"
if $has_standard; then
  bl_seg "$IC_LINT" Standard "$standard_version"
elif [[ -n "$rubocop_version" ]]; then
  _rcv="$rubocop_version"
  [[ "$_rcv" == "present" ]] && _rcv=""
  bl_seg "$IC_LINT" RuboCop "$_rcv"
fi
$has_erb_lint && bl_seg "$IC_LINT" erb_lint "$erb_lint_version"
$has_brakeman && bl_version_seg "$IC_LINT" Brakeman "$brakeman_version"
$has_sidekiq && bl_version_seg "$IC_QUEUE" Sidekiq "$sidekiq_version"
$has_solid_queue && bl_seg "$IC_QUEUE" "Solid Queue" "$solid_queue_version"
$has_good_job    && bl_seg "$IC_QUEUE" GoodJob "$good_job_version"
$has_devise  && bl_version_seg "$IC_AUTH" Devise "$devise_version"
$has_rake    && bl_version_seg "$IC_BUILD" Rake

bl_bar_finish "$_bar_gradient"
