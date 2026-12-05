#!/usr/bin/env bats
# Integration tests for the php bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; hide_laravel_cli; }
teardown() { teardown_fake_proj; }

@test "php: exits silently when no composer.json" {
  bar_run php "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "php: renders PHP segment when composer.json exists" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHP"* ]] || false
}

@test "php: renders Laravel version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/framework","version":"v13.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel"* ]] || false
  [[ "$BAR_OUTPUT" == *"13.0.0"* ]] || false
}

@test "php: renders Livewire version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"livewire/livewire","version":"v4.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Livewire"* ]] || false
  [[ "$BAR_OUTPUT" == *"4.0.0"* ]] || false
}

@test "php: renders Filament version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"filament/filament","version":"v5.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Filament"* ]] || false
  [[ "$BAR_OUTPUT" == *"5.0.0"* ]] || false
}

@test "php: renders Pest from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"pestphp/pest","version":"v2.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pest"* ]] || false
  [[ "$BAR_OUTPUT" == *"2.0.0"* ]] || false
}

@test "php: renders PHPUnit from composer.lock when no Pest" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"phpunit/phpunit","version":"v10.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHPUnit"* ]] || false
  [[ "$BAR_OUTPUT" == *"10.0.0"* ]] || false
}

@test "php: Pest suppresses PHPUnit" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"pestphp/pest","version":"v2.0.0"},{"name":"phpunit/phpunit","version":"v10.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pest"* ]] || false
  [[ "$BAR_OUTPUT" != *"PHPUnit"* ]] || false
}

@test "php: renders PHPStan from composer.lock with version" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"phpstan/phpstan","version":"v1.10.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHPStan"* ]] || false
  [[ "$BAR_OUTPUT" == *"1.10.0"* ]] || false
}

@test "php: renders PHPStan from phpstan.neon config file" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  printf 'level: 5\n' > "$FAKE_PROJ/phpstan.neon"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHPStan"* ]] || false
}

@test "php: renders Larastan instead of PHPStan when both are present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"nunomaduro/larastan","version":"v2.9.0"},{"name":"phpstan/phpstan","version":"v1.10.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Larastan"* ]] || false
  [[ "$BAR_OUTPUT" != *"PHPStan"* ]] || false
}

@test "php: renders Larastan with version" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"nunomaduro/larastan","version":"v2.9.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Larastan"* ]] || false
  [[ "$BAR_OUTPUT" == *"2.9.0"* ]] || false
}

@test "php: renders Larastan (larastan/larastan) instead of PHPStan when both are present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"larastan/larastan","version":"v3.0.0"},{"name":"phpstan/phpstan","version":"v2.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Larastan"* ]] || false
  [[ "$BAR_OUTPUT" != *"PHPStan"* ]] || false
}

@test "php: renders Larastan (larastan/larastan) with version" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"larastan/larastan","version":"v3.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Larastan"* ]] || false
  [[ "$BAR_OUTPUT" == *"3.0.0"* ]] || false
}

@test "php: renders Pint instead of PHP-CS-Fixer when both are present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"laravel/pint","version":"v1.18.0"},{"name":"friendsofphp/php-cs-fixer","version":"v3.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pint"* ]] || false
  [[ "$BAR_OUTPUT" != *"CS Fixer"* ]] || false
}

@test "php: renders Pint with version" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"laravel/pint","version":"v1.18.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pint"* ]] || false
  [[ "$BAR_OUTPUT" == *"1.18.0"* ]] || false
}

@test "php: renders PHP-CS-Fixer from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"friendsofphp/php-cs-fixer","version":"v3.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"CS Fixer"* ]] || false
  [[ "$BAR_OUTPUT" == *"3.0.0"* ]] || false
}

@test "php: PHP version segment includes v prefix" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  local _bin; _bin=$(mktemp -d)
  printf '#!/bin/sh\nprintf "8.2"\n' > "$_bin/php"
  chmod +x "$_bin/php"
  PATH="$_bin:$PATH" bar_run php "$FAKE_PROJ"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" == *"PHP"* ]] || false
  [[ "$BAR_OUTPUT" == *"v8.2"* ]] || false
}

@test "php: Boost renders normally (no boost.json)" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/boost","version":"v1.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Boost"* ]] || false
  [[ "$BAR_OUTPUT" == *"v1.0.0"* ]] || false
  [[ "$BAR_OUTPUT" != *"⚠"* ]] || false
}

@test "php: Boost renders with warning when boost.json missing claude_code agent" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/boost","version":"v1.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  printf '{"agents":[]}\n' > "$FAKE_PROJ/boost.json"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Boost"* ]] || false
  [[ "$BAR_OUTPUT" == *"v1.0.0"* ]] || false
  [[ "$BAR_OUTPUT" == *"⚠"* ]] || false
}

# ── Doctrine ORM (slot 6 — ORM sub-slot) ──────────────────────────────────────

@test "php: renders Doctrine from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"doctrine/orm","version":"v3.3.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Doctrine"* ]] || false
  [[ "$BAR_OUTPUT" == *"3.3.0"* ]] || false
}

@test "php: renders Doctrine from composer.lock require-dev" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"doctrine/orm","version":"v2.19.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Doctrine"* ]] || false
  [[ "$BAR_OUTPUT" == *"2.19.0"* ]] || false
}

@test "php: Doctrine suppressed when Laravel is present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/framework","version":"v11.0.0"},{"name":"doctrine/orm","version":"v3.3.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel"* ]] || false
  [[ "$BAR_OUTPUT" != *"Doctrine"* ]] || false
}

# ── Rector (slot 6 — end) ─────────────────────────────────────────────────────

@test "php: renders Rector from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"rector/rector","version":"v1.2.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rector"* ]] || false
  [[ "$BAR_OUTPUT" == *"1.2.0"* ]] || false
}

@test "php: renders Rector from composer.lock require section" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"rector/rector","version":"v1.2.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rector"* ]] || false
  [[ "$BAR_OUTPUT" == *"1.2.0"* ]] || false
}

# ── Flock local URL ──────────────────────────────────────────────────────────
# _mock_flock PROJ_DIR URL: puts a fake `flock` on $_bin whose `flock sites`
# lists PROJ_DIR at URL (the table format of Flock 1.0), plus an unrelated site.
_mock_flock() {
  _bin=$(mktemp -d)
  cat > "$_bin/flock" <<EOF
#!/bin/sh
[ "\$1" = sites ] || exit 64
printf '%-12s  %-3s  %-34s  %-17s  %s\n' SITE PHP URL ROOT PATH
printf '%-12s  %-3s  %-34s  %-17s  %s\n' other 8.5 https://other.test 'public (detected)' /elsewhere/other
printf '%-12s  %-3s  %-34s  %-17s  %s\n' served 8.5 '$2' 'public (detected)' '$1'
EOF
  chmod +x "$_bin/flock"
}

@test "php: renders Flock URL for the site whose path is the project" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  _mock_flock "$FAKE_PROJ" https://feature-x.my-app.test
  PATH="$_bin:$PATH" bar_run php "$FAKE_PROJ"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" == *"feature-x.my-app.test"* ]] || false
  [[ "$BAR_OUTPUT" != *"other.test"* ]] || false
  [[ "$BAR_OUTPUT_RAW" == *"https://feature-x.my-app.test"* ]] || false
}

@test "php: matches a Flock site whose path contains spaces" {
  local proj="$FAKE_PROJ/My Sites/app"
  mkdir -p "$proj"
  printf '{"name":"test/app"}\n' > "$proj/composer.json"
  _mock_flock "$proj" http://app.test
  PATH="$_bin:$PATH" bar_run php "$proj"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" == *"app.test"* ]] || false
  [[ "$BAR_OUTPUT_RAW" == *"http://app.test"* ]] || false
}

@test "php: Flock URL suppresses the Herd URL" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  _mock_flock "$FAKE_PROJ" https://flock-site.test
  printf '#!/bin/sh\nexit 0\n' > "$_bin/herd"
  chmod +x "$_bin/herd"
  PATH="$_bin:$PATH" bar_run php "$FAKE_PROJ"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" == *"flock-site.test"* ]] || false
  [[ "$BAR_OUTPUT" != *"$(basename "$FAKE_PROJ").test"* ]] || false
}

@test "php: no Flock URL when Flock does not serve the project" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  _mock_flock /elsewhere/served https://served.test
  PATH="$_bin:$PATH" bar_run php "$FAKE_PROJ"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" != *".test"* ]] || false
}

@test "php: ignores a flock binary that is not Flock (util-linux flock)" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  _bin=$(mktemp -d)
  printf '#!/bin/sh\necho "flock: bad file descriptor number: %%s" "$1" >&2\nexit 64\n' > "$_bin/flock"
  chmod +x "$_bin/flock"
  PATH="$_bin:$PATH" bar_run php "$FAKE_PROJ"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" == *"PHP"* ]] || false
  [[ "$BAR_OUTPUT" != *".test"* ]] || false
  [[ "$BAR_OUTPUT" != *"flock"* ]] || false
}

# ── Laravel add-ons (slot 4) ──────────────────────────────────────────────────

@test "php: renders Horizon version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/horizon","version":"v5.30.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Horizon v5.30.0"* ]] || false
}

@test "php: renders Pulse version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/pulse","version":"v1.4.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pulse v1.4.0"* ]] || false
}

@test "php: renders Sanctum version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/sanctum","version":"v4.0.8"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Sanctum v4.0.8"* ]] || false
}

@test "php: renders Folio version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/folio","version":"v1.1.10"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Folio v1.1.10"* ]] || false
}

@test "php: renders Volt version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"livewire/volt","version":"v1.7.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Volt v1.7.0"* ]] || false
}

@test "php: Laravel add-ons sit between framework and testing in order" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/framework","version":"v12.1.0"},{"name":"laravel/horizon","version":"v5.30.0"},{"name":"laravel/pulse","version":"v1.4.0"},{"name":"laravel/sanctum","version":"v4.0.8"},{"name":"laravel/folio","version":"v1.1.10"},{"name":"livewire/livewire","version":"v3.6.0"},{"name":"livewire/volt","version":"v1.7.0"}],"packages-dev":[{"name":"pestphp/pest","version":"v3.7.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel v12.1.0 | Horizon v5.30.0 | Pulse v1.4.0 | Sanctum v4.0.8 | Folio v1.1.10 | Livewire v3.6.0 | Volt v1.7.0 | Pest v3.7.0"* ]] || false
}

# ── Testing (slot 5) ──────────────────────────────────────────────────────────

@test "php: renders Dusk version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"laravel/dusk","version":"v8.3.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Dusk v8.3.0"* ]] || false
}

@test "php: renders Infection version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"infection/infection","version":"0.29.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Infection v0.29.0"* ]] || false
}

@test "php: renders Codeception version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"codeception/codeception","version":"5.2.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Codeception v5.2.0"* ]] || false
}

@test "php: renders Behat version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"behat/behat","version":"v3.19.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Behat v3.19.0"* ]] || false
}

@test "php: Pest does not suppress Dusk, Infection, Codeception or Behat" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"pestphp/pest","version":"v3.7.0"},{"name":"laravel/dusk","version":"v8.3.0"},{"name":"infection/infection","version":"0.29.0"},{"name":"codeception/codeception","version":"5.2.0"},{"name":"behat/behat","version":"v3.19.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pest v3.7.0 | Dusk v8.3.0 | Infection v0.29.0 | Codeception v5.2.0 | Behat v3.19.0"* ]] || false
}

# ── Static analysis (slot 6) ──────────────────────────────────────────────────

@test "php: renders Psalm version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"vimeo/psalm","version":"6.8.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Psalm v6.8.0"* ]] || false
}

@test "php: renders Psalm when psalm.xml present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '<psalm/>\n' > "$FAKE_PROJ/psalm.xml"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Psalm"* ]] || false
}

@test "php: renders PHP_CodeSniffer version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"squizlabs/php_codesniffer","version":"3.11.3"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHP_CodeSniffer v3.11.3"* ]] || false
}

@test "php: renders PHP_CodeSniffer when phpcs.xml present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '<ruleset/>\n' > "$FAKE_PROJ/phpcs.xml"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHP_CodeSniffer"* ]] || false
}

@test "php: renders PHP_CodeSniffer when phpcs.xml.dist present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '<ruleset/>\n' > "$FAKE_PROJ/phpcs.xml.dist"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHP_CodeSniffer"* ]] || false
}

@test "php: renders PHP_CodeSniffer when .phpcs.xml present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '<ruleset/>\n' > "$FAKE_PROJ/.phpcs.xml"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHP_CodeSniffer"* ]] || false
}

@test "php: static analysis order is PHPStan, Psalm, Pint, PHP_CodeSniffer, Rector" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"phpstan/phpstan","version":"2.1.0"},{"name":"vimeo/psalm","version":"6.8.0"},{"name":"laravel/pint","version":"v1.21.0"},{"name":"squizlabs/php_codesniffer","version":"3.11.3"},{"name":"rector/rector","version":"2.0.9"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHPStan v2.1.0 | Psalm v6.8.0 | Pint v1.21.0 | PHP_CodeSniffer v3.11.3 | Rector v2.0.9"* ]] || false
}

# ── BOTTOMLINE_SIGNAL_DIR: config file beside a manifest in a subdirectory ───

@test "php: renders PHPStan from a config file in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/api"
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/api/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[]}' > "$FAKE_PROJ/api/composer.lock"
  printf 'level: 5\n' > "$FAKE_PROJ/api/phpstan.neon"
  bar_run php "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/api"
  [[ "$BAR_OUTPUT" == *"PHPStan"* ]] || false
}

# ── Laravel CLI ───────────────────────────────────────────────────────────────

@test "php: renders Laravel CLI version after Laravel" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/framework","version":"v13.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  printf '#!/bin/sh\necho "Laravel CLI 0.3.0"\n' > "$FAKE_PROJ/bin/laravel"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel v13.0.0"*"Laravel CLI v0.3.0"* ]] || false
}

@test "php: no Laravel CLI segment for the older Laravel Installer" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/framework","version":"v13.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  printf '#!/bin/sh\necho "Laravel Installer 5.9.2"\n' > "$FAKE_PROJ/bin/laravel"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Laravel CLI"* ]] || false
  [[ "$BAR_OUTPUT" != *"5.9.2"* ]] || false
}

@test "php: no Laravel CLI segment without Laravel" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '#!/bin/sh\necho "Laravel CLI 0.3.0"\n' > "$FAKE_PROJ/bin/laravel"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Laravel CLI"* ]] || false
}
