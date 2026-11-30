#!/usr/bin/env bats
# Integration tests for the php bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "php: exits silently when no composer.json" {
  bar_run php "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "php: renders PHP segment when composer.json exists" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHP"* ]]
}

@test "php: renders Laravel version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/framework","version":"v13.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel"* ]]
  [[ "$BAR_OUTPUT" == *"13.0.0"* ]]
}

@test "php: renders Livewire version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"livewire/livewire","version":"v4.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Livewire"* ]]
  [[ "$BAR_OUTPUT" == *"4.0.0"* ]]
}

@test "php: renders Filament version from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"filament/filament","version":"v5.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Filament"* ]]
  [[ "$BAR_OUTPUT" == *"5.0.0"* ]]
}

@test "php: renders Pest from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"pestphp/pest","version":"v2.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pest"* ]]
  [[ "$BAR_OUTPUT" == *"2.0.0"* ]]
}

@test "php: renders PHPUnit from composer.lock when no Pest" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"phpunit/phpunit","version":"v10.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHPUnit"* ]]
  [[ "$BAR_OUTPUT" == *"10.0.0"* ]]
}

@test "php: Pest suppresses PHPUnit" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"pestphp/pest","version":"v2.0.0"},{"name":"phpunit/phpunit","version":"v10.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pest"* ]]
  [[ "$BAR_OUTPUT" != *"PHPUnit"* ]]
}

@test "php: renders PHPStan from composer.lock with version" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"phpstan/phpstan","version":"v1.10.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHPStan"* ]]
  [[ "$BAR_OUTPUT" == *"1.10.0"* ]]
}

@test "php: renders PHPStan from phpstan.neon config file" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  printf 'level: 5\n' > "$FAKE_PROJ/phpstan.neon"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PHPStan"* ]]
}

@test "php: renders Larastan instead of PHPStan when both are present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"nunomaduro/larastan","version":"v2.9.0"},{"name":"phpstan/phpstan","version":"v1.10.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Larastan"* ]]
  [[ "$BAR_OUTPUT" != *"PHPStan"* ]]
}

@test "php: renders Larastan with version" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"nunomaduro/larastan","version":"v2.9.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Larastan"* ]]
  [[ "$BAR_OUTPUT" == *"2.9.0"* ]]
}

@test "php: renders Larastan (larastan/larastan) instead of PHPStan when both are present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"larastan/larastan","version":"v3.0.0"},{"name":"phpstan/phpstan","version":"v2.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Larastan"* ]]
  [[ "$BAR_OUTPUT" != *"PHPStan"* ]]
}

@test "php: renders Larastan (larastan/larastan) with version" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"larastan/larastan","version":"v3.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Larastan"* ]]
  [[ "$BAR_OUTPUT" == *"3.0.0"* ]]
}

@test "php: renders Pint instead of PHP-CS-Fixer when both are present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"laravel/pint","version":"v1.18.0"},{"name":"friendsofphp/php-cs-fixer","version":"v3.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pint"* ]]
  [[ "$BAR_OUTPUT" != *"CS Fixer"* ]]
}

@test "php: renders Pint with version" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"laravel/pint","version":"v1.18.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pint"* ]]
  [[ "$BAR_OUTPUT" == *"1.18.0"* ]]
}

@test "php: renders PHP-CS-Fixer from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"friendsofphp/php-cs-fixer","version":"v3.0.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"CS Fixer"* ]]
  [[ "$BAR_OUTPUT" == *"3.0.0"* ]]
}

@test "php: PHP version segment includes v prefix" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  local _bin; _bin=$(mktemp -d)
  printf '#!/bin/sh\nprintf "8.2"\n' > "$_bin/php"
  chmod +x "$_bin/php"
  PATH="$_bin:$PATH" bar_run php "$FAKE_PROJ"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" == *"PHP"* ]]
  [[ "$BAR_OUTPUT" == *"v8.2"* ]]
}

@test "php: Boost renders normally (no boost.json)" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/boost","version":"v1.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Boost"* ]]
  [[ "$BAR_OUTPUT" == *"v1.0.0"* ]]
  [[ "$BAR_OUTPUT" != *"⚠"* ]]
}

@test "php: Boost renders with warning when boost.json missing claude_code agent" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/boost","version":"v1.0.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  printf '{"agents":[]}\n' > "$FAKE_PROJ/boost.json"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Boost"* ]]
  [[ "$BAR_OUTPUT" == *"v1.0.0"* ]]
  [[ "$BAR_OUTPUT" == *"⚠"* ]]
}

# ── Doctrine ORM (slot 6 — ORM sub-slot) ──────────────────────────────────────

@test "php: renders Doctrine from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"doctrine/orm","version":"v3.3.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Doctrine"* ]]
  [[ "$BAR_OUTPUT" == *"3.3.0"* ]]
}

@test "php: renders Doctrine from composer.lock require-dev" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"doctrine/orm","version":"v2.19.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Doctrine"* ]]
  [[ "$BAR_OUTPUT" == *"2.19.0"* ]]
}

@test "php: Doctrine suppressed when Laravel is present" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"laravel/framework","version":"v11.0.0"},{"name":"doctrine/orm","version":"v3.3.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel"* ]]
  [[ "$BAR_OUTPUT" != *"Doctrine"* ]]
}

# ── Rector (slot 6 — end) ─────────────────────────────────────────────────────

@test "php: renders Rector from composer.lock" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[],"packages-dev":[{"name":"rector/rector","version":"v1.2.0"}]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rector"* ]]
  [[ "$BAR_OUTPUT" == *"1.2.0"* ]]
}

@test "php: renders Rector from composer.lock require section" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  printf '%s\n' '{"packages":[{"name":"rector/rector","version":"v1.2.0"}],"packages-dev":[]}' \
    > "$FAKE_PROJ/composer.lock"
  bar_run php "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rector"* ]]
  [[ "$BAR_OUTPUT" == *"1.2.0"* ]]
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
  [[ "$BAR_OUTPUT" == *"feature-x.my-app.test"* ]]
  [[ "$BAR_OUTPUT" != *"other.test"* ]]
  [[ "$BAR_OUTPUT_RAW" == *"https://feature-x.my-app.test"* ]]
}

@test "php: matches a Flock site whose path contains spaces" {
  local proj="$FAKE_PROJ/My Sites/app"
  mkdir -p "$proj"
  printf '{"name":"test/app"}\n' > "$proj/composer.json"
  _mock_flock "$proj" http://app.test
  PATH="$_bin:$PATH" bar_run php "$proj"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" == *"app.test"* ]]
  [[ "$BAR_OUTPUT_RAW" == *"http://app.test"* ]]
}

@test "php: Flock URL suppresses the Herd URL" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  _mock_flock "$FAKE_PROJ" https://flock-site.test
  printf '#!/bin/sh\nexit 0\n' > "$_bin/herd"
  chmod +x "$_bin/herd"
  PATH="$_bin:$PATH" bar_run php "$FAKE_PROJ"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" == *"flock-site.test"* ]]
  [[ "$BAR_OUTPUT" != *"$(basename "$FAKE_PROJ").test"* ]]
}

@test "php: no Flock URL when Flock does not serve the project" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  _mock_flock /elsewhere/served https://served.test
  PATH="$_bin:$PATH" bar_run php "$FAKE_PROJ"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" != *".test"* ]]
}

@test "php: ignores a flock binary that is not Flock (util-linux flock)" {
  printf '{"name":"test/app"}\n' > "$FAKE_PROJ/composer.json"
  _bin=$(mktemp -d)
  printf '#!/bin/sh\necho "flock: bad file descriptor number: %%s" "$1" >&2\nexit 64\n' > "$_bin/flock"
  chmod +x "$_bin/flock"
  PATH="$_bin:$PATH" bar_run php "$FAKE_PROJ"
  rm -rf "$_bin"
  [[ "$BAR_OUTPUT" == *"PHP"* ]]
  [[ "$BAR_OUTPUT" != *".test"* ]]
  [[ "$BAR_OUTPUT" != *"flock"* ]]
}
