#!/usr/bin/env bats
# Unit tests for bl_clean / bl_clean_to (lib/ansi.sh) — strips terminal
# control characters from file-, git-, API- and payload-derived values.

bats_require_minimum_version 1.5.0
load '../helpers'

source "$BOTTOMLINE_ROOT/lib/ansi.sh"

@test "bl_clean: plain ASCII passes through unchanged" {
  run bl_clean 'v1.2.3-beta+build'
  [ "$output" = 'v1.2.3-beta+build' ]
}

@test "bl_clean: removes ESC from a CSI sequence" {
  run bl_clean $'1.0\e[2J\e[31mred'
  [ "$output" = '1.0[2J[31mred' ]
}

@test "bl_clean: removes ESC and BEL from an OSC 52 clipboard write" {
  run bl_clean $'x\e]52;c;SGVsbG8=\ay'
  [ "$output" = 'x]52;c;SGVsbG8=y' ]
}

@test "bl_clean: removes ESC from an OSC 8 hyperlink" {
  run bl_clean $'\e]8;;https://example.invalid\e\\click\e]8;;\e\\'
  [ "$output" = ']8;;https://example.invalid\click]8;;\' ]
}

@test "bl_clean: removes CR, DEL and other C0 controls" {
  run bl_clean $'a\rb\x7fc\x01d\x1fe\x08f'
  [ "$output" = 'abcdef' ]
}

@test "bl_clean: tab and newline become a space" {
  run bl_clean $'one\ttwo\nthree'
  [ "$output" = 'one two three' ]
}

@test "bl_clean: removes a UTF-8 encoded C1 CSI (U+009B)" {
  run bl_clean $'a\xc2\x9b2Jb'
  [ "$output" = 'a2Jb' ]
}

@test "bl_clean: keeps accented names and multi-byte glyphs" {
  local v=$'Jos\xc3\xa9 M\xc3\xbcller \xc3\x98ystein \xef\x8b\x9b \xf0\x9f\x9b\x91 \xe2\x9a\xa0'
  run bl_clean "$v"
  [ "$output" = "$v" ]
}

@test "bl_clean: keeps glyphs whose continuation bytes are 0x80-0x9F" {
  # U+2026 (e2 80 a6) and U+1F6D1 (f0 9f 9b 91) carry bytes in the C1 range.
  run bl_clean $'\xe2\x80\xa6\xf0\x9f\x9b\x91'
  [ "$output" = $'\xe2\x80\xa6\xf0\x9f\x9b\x91' ]
}

@test "bl_clean: keeps glyphs under LC_ALL=C too" {
  local v=$'Jos\xc3\xa9 \xf0\x9f\x9b\x91'
  run env LC_ALL=C bash -c 'source "$1"; bl_clean "$2"' _ "$BOTTOMLINE_ROOT/lib/ansi.sh" "$v"
  [ "$output" = "$v" ]
}

@test "bl_clean: caps the length with an ellipsis" {
  run bl_clean 'abcdefghij' 4
  [ "$output" = 'abcd…' ]
}

@test "bl_clean: default cap is 128 characters plus the ellipsis" {
  local long; long=$(printf 'x%.0s' {1..200})
  run bl_clean "$long"
  [ "$output" = "${long:0:128}…" ]
}

@test "bl_clean: empty input gives empty output" {
  run bl_clean ''
  [ "$output" = '' ]
}

@test "bl_clean_to: stores the result in the named variable" {
  local out
  bl_clean_to out $'a\e[0mb'
  [ "$out" = 'a[0mb' ]
}

@test "bl_clean_to: works when the target variable is the input variable" {
  local version=$'1.2\a'
  bl_clean_to version "$version"
  [ "$version" = '1.2' ]
}

@test "bl_clean_to: leaves LC_ALL unset when it was unset" {
  unset LC_ALL
  local out
  bl_clean_to out $'a\eb'
  [ -z "${LC_ALL+x}" ]
}

@test "bl_clean_to: rejects an invalid variable name" {
  run bl_clean_to 'bad-name' 'x'
  [ "$status" -eq 1 ]
}

@test "bl_clean: under LC_ALL=C the cap never cuts a 2-byte UTF-8 character" {
  local s; s="$(printf '%0127d' 0)"$'\xc3\xa9'
  run env LC_ALL=C bash -c 'source "$1"; bl_clean "$2" 128' _ "$BOTTOMLINE_ROOT/lib/ansi.sh" "$s"
  [ "$output" = "$(printf '%0127d' 0)…" ]
}

@test "bl_clean: under LC_ALL=C the cap never cuts a 3- or 4-byte UTF-8 character" {
  local s3 s4; s3="$(printf '%0126d' 0)"$'\xe2\x82\xac'; s4="$(printf '%0125d' 0)"$'\xf0\x9f\x9b\x91'
  run env LC_ALL=C bash -c 'source "$1"; bl_clean "$2" 128' _ "$BOTTOMLINE_ROOT/lib/ansi.sh" "$s3"
  [ "$output" = "$(printf '%0126d' 0)…" ]
  run env LC_ALL=C bash -c 'source "$1"; bl_clean "$2" 128' _ "$BOTTOMLINE_ROOT/lib/ansi.sh" "$s4"
  [ "$output" = "$(printf '%0125d' 0)…" ]
}

@test "bl_clean: under LC_ALL=C a complete character at the cap is kept" {
  local s; s="$(printf '%0126d' 0)"$'\xc3\xa9'"xyz"
  run env LC_ALL=C bash -c 'source "$1"; bl_clean "$2" 128' _ "$BOTTOMLINE_ROOT/lib/ansi.sh" "$s"
  [ "$output" = "$(printf '%0126d' 0)"$'\xc3\xa9'"…" ]
}
