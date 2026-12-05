#!/usr/bin/env bats
# Integration tests for the rust bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; hide_laravel_cli; }
teardown() { teardown_fake_proj; }

@test "rust: exits silently when no Cargo.toml" {
  bar_run rust "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "rust: renders Rust and edition from Cargo.toml" {
  printf '[package]\nname = "myapp"\nversion = "0.1.0"\nedition = "2021"\n' \
    > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rust"* ]] || false
  [[ "$BAR_OUTPUT" == *"2021"* ]] || false
}

@test "rust: renders workspace flag when [workspace] present in Cargo.toml" {
  printf '[workspace]\nmembers = ["crate-a", "crate-b"]\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"workspace"* ]] || false
}

@test "rust: no workspace flag for a regular crate" {
  printf '[package]\nname = "myapp"\nversion = "0.1.0"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"workspace"* ]] || false
}

@test "rust: renders actix-web when present in Cargo.toml" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\nactix-web = "4"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Actix"* ]] || false
}

@test "rust: renders axum when present in Cargo.toml" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\naxum = "0.7"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"axum"* ]] || false
}

@test "rust: renders tokio when present in Cargo.toml" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\ntokio = { version = "1", features = ["full"] }\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Tokio"* ]] || false
}

@test "rust: renders sqlx when present in Cargo.toml" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\nsqlx = "0.7"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"sqlx"* ]] || false
}

@test "rust: renders nextest when binary on PATH" {
  printf '[package]\nname="x"\nedition="2021"\n' > "$FAKE_PROJ/Cargo.toml"
  printf '#!/bin/sh\necho ok\n' > "$FAKE_PROJ/cargo-nextest"
  chmod +x "$FAKE_PROJ/cargo-nextest"
  PATH="$FAKE_PROJ:$PATH" bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"nextest"* ]] || false
}

@test "rust: renders clippy when binary on PATH" {
  printf '[package]\nname="x"\nedition="2021"\n' > "$FAKE_PROJ/Cargo.toml"
  printf '#!/bin/sh\necho ok\n' > "$FAKE_PROJ/cargo-clippy"
  chmod +x "$FAKE_PROJ/cargo-clippy"
  PATH="$FAKE_PROJ:$PATH" bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Clippy"* ]] || false
}

@test "rust: renders Clap when present in Cargo.toml" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\nclap = "4"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Clap"* ]] || false
}

@test "rust: Clap and web framework both render (not mutually exclusive)" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\naxum = "0.7"\nclap = "4"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"axum"* ]] || false
  [[ "$BAR_OUTPUT" == *"Clap"* ]] || false
}

@test "rust: renders Tonic when present in Cargo.toml" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\ntonic = "0.12"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Tonic"* ]] || false
}

@test "rust: renders SeaORM when present in Cargo.toml" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\nsea-orm = "1.0"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SeaORM"* ]] || false
}

@test "rust: multiple ORMs render simultaneously in order" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\nsea-orm = "1.0"\ndiesel = "2"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"diesel"* ]] || false
  [[ "$BAR_OUTPUT" == *"SeaORM"* ]] || false
  d_pos=$(printf '%s' "$BAR_OUTPUT" | awk '{print index($0,"diesel")}')
  s_pos=$(printf '%s' "$BAR_OUTPUT" | awk '{print index($0,"SeaORM")}')
  (( d_pos < s_pos ))
}

@test "rust: shows Tokio version from Cargo.lock" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\ntokio = "1"\n' > "$FAKE_PROJ/Cargo.toml"
  printf '[[package]]\nname = "tokio"\nversion = "1.41.0"\n' > "$FAKE_PROJ/Cargo.lock"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Tokio v1.41.0"* ]] || false
}

# ── Toolchain channel (slot 1) ───────────────────────────────────────────────

@test "rust: shows toolchain channel from rust-toolchain.toml" {
  printf '[package]\nname="x"\nedition="2021"\n' > "$FAKE_PROJ/Cargo.toml"
  printf '[toolchain]\nchannel = "nightly"\n' > "$FAKE_PROJ/rust-toolchain.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rust nightly · 2021"* ]] || false
}

@test "rust: shows a numeric toolchain channel as a version" {
  printf '[package]\nname="x"\nedition="2021"\n' > "$FAKE_PROJ/Cargo.toml"
  printf '[toolchain]\nchannel = "1.82"\ncomponents = ["rustfmt"]\n' > "$FAKE_PROJ/rust-toolchain.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rust v1.82"* ]] || false
}

@test "rust: shows channel from a legacy rust-toolchain file" {
  printf '[package]\nname="x"\nedition="2021"\n' > "$FAKE_PROJ/Cargo.toml"
  printf 'stable\n' > "$FAKE_PROJ/rust-toolchain"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Rust stable"* ]] || false
}

# ── App frameworks (slot 3) ──────────────────────────────────────────────────

@test "rust: renders Tauri with version from Cargo.lock" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\ntauri = { version = "2", features = [] }\n' > "$FAKE_PROJ/Cargo.toml"
  printf '[[package]]\nname = "tauri"\nversion = "2.1.1"\n' > "$FAKE_PROJ/Cargo.lock"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Tauri v2.1.1"* ]] || false
}

@test "rust: renders Bevy when present in Cargo.toml" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\nbevy = "0.14"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Bevy"* ]] || false
}

@test "rust: renders Leptos after axum (both slot 3)" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\naxum = "0.7"\nleptos = "0.6"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"axum"*"Leptos"* ]] || false
}

@test "rust: renders Dioxus from a workspace dependency" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\ndioxus.workspace = true\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Dioxus"* ]] || false
}

@test "rust: does not render Bevy for a bevy_* sub-crate only" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\nbevy_ecs = "0.14"\nleptos = "0.6"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Leptos"* ]] || false
  [[ "$BAR_OUTPUT" != *"Bevy"* ]] || false
}

# ── Testing libraries (slot 5) ───────────────────────────────────────────────

@test "rust: renders insta, proptest, mockall and Criterion from dev-dependencies" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dev-dependencies]\ninsta = "1"\nproptest = "1"\nmockall = "0.13"\ncriterion = "0.5"\n' > "$FAKE_PROJ/Cargo.toml"
  printf '[[package]]\nname = "insta"\nversion = "1.41.1"\n' > "$FAKE_PROJ/Cargo.lock"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"insta v1.41.1"*"proptest"*"mockall"*"Criterion"* ]] || false
}

@test "rust: testing libraries come after frameworks and before tooling" {
  printf '[package]\nname="x"\nedition="2021"\n\n[dependencies]\nbevy = "0.14"\nsqlx = "0.7"\n\n[dev-dependencies]\nproptest = "1"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Bevy"*"proptest"*"sqlx"* ]] || false
}

@test "rust: an ESC sequence in the toolchain channel is not rendered (bl_clean)" {
  printf '[package]\nname = "myapp"\n' > "$FAKE_PROJ/Cargo.toml"
  printf '[toolchain]\nchannel = "nightly\033[2J\033]52;c;SGVsbG8=\007"\n' > "$FAKE_PROJ/rust-toolchain.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT_RAW" != *$'\e[2J'* ]] || false
  [[ "$BAR_OUTPUT_RAW" != *$'\e]52'* ]] || false
  [[ "$BAR_OUTPUT_RAW" != *$'\a'* ]] || false
  [[ "$BAR_OUTPUT" == *"nightly[2J]52;c;SGVsbG8="* ]] || false
}

# ── BOTTOMLINE_SIGNAL_DIR: config file beside a manifest in a subdirectory ───

@test "rust: renders nextest from a config file in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/core/.config"
  printf '[package]\nname="x"\nedition="2021"\n' > "$FAKE_PROJ/core/Cargo.toml"
  printf '[profile.default]\n' > "$FAKE_PROJ/core/.config/nextest.toml"
  bar_run rust "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/core"
  [[ "$BAR_OUTPUT" == *"nextest"* ]] || false
}

# ── Fix round 4 ───────────────────────────────────────────────────────────────

@test "rust: rust-toolchain.toml without a channel key shows no channel" {
  printf '[package]\nname = "x"\nedition = "2021"\n' > "$FAKE_PROJ/Cargo.toml"
  printf '[toolchain]\ncomponents = ["rustfmt", "clippy"]\n' > "$FAKE_PROJ/rust-toolchain.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"2021"* ]] || false
  [[ "$BAR_OUTPUT" != *"[toolchain]"* ]] || false
  [[ "$BAR_OUTPUT" != *"toolchain"* ]] || false
}

@test "rust: reads a single-quoted channel from rust-toolchain.toml" {
  printf '[package]\nname = "x"\n' > "$FAKE_PROJ/Cargo.toml"
  printf "[toolchain]\nchannel = 'nightly-2024-05-01'\n" > "$FAKE_PROJ/rust-toolchain.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"nightly-2024-05-01"* ]] || false
  [[ "$BAR_OUTPUT" != *"'"* ]] || false
}

@test "rust: a [features] key named like a crate is not a dependency" {
  printf '[package]\nname = "x"\nedition = "2021"\n\n[features]\nbevy = []\naxum = []\ntokio = []\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"2021"* ]] || false
  [[ "$BAR_OUTPUT" != *"Bevy"* ]] || false
  [[ "$BAR_OUTPUT" != *"axum"* ]] || false
  [[ "$BAR_OUTPUT" != *"Tokio"* ]] || false
}

@test "rust: a crate under [target.*.dependencies] counts as a dependency" {
  printf "[package]\nname = \"x\"\n\n[target.'cfg(unix)'.dependencies]\nbevy = \"0.14\"\n" > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Bevy"* ]] || false
}

@test "rust: a crate in a [dev-dependencies.name] table counts" {
  printf '[package]\nname = "x"\n\n[dev-dependencies.proptest]\nversion = "1"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"proptest"* ]] || false
}

# ── Laravel Rust (slot 3) ────────────────────────────────────────────────────

@test "rust: renders Laravel Rust with version from Cargo.lock" {
  printf '[package]\nname="app"\nedition="2024"\n\n[dependencies]\nlaravel-rust = { version = "0.4", features = ["database-postgres"] }\n' > "$FAKE_PROJ/Cargo.toml"
  printf '[[package]]\nname = "laravel-rust"\nversion = "0.4.2"\n' > "$FAKE_PROJ/Cargo.lock"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel Rust v0.4.2"* ]] || false
}

@test "rust: Laravel Rust suppresses the axum it is built on" {
  printf '[package]\nname="app"\nedition="2024"\n\n[dependencies]\naxum = "0.8"\nlaravel-rust = "0.4"\ntokio = "1"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel Rust"*"Tokio"* ]] || false
  [[ "$BAR_OUTPUT" != *"axum"* ]] || false
}

@test "rust: Laravel Rust from a [dependencies.laravel-rust] table" {
  printf '[package]\nname="app"\nedition="2024"\n\n[dependencies.laravel-rust]\nversion = "0.4"\n' > "$FAKE_PROJ/Cargo.toml"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel Rust"* ]] || false
}

# ── Laravel CLI ───────────────────────────────────────────────────────────────

@test "rust: renders Laravel CLI version after Laravel Rust" {
  printf '[package]\nname="app"\nedition="2024"\n\n[dependencies]\nlaravel-rust = "0.4"\n' > "$FAKE_PROJ/Cargo.toml"
  printf '#!/bin/sh\necho "Laravel CLI 0.3.0"\n' > "$FAKE_PROJ/bin/laravel"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel Rust"*"Laravel CLI v0.3.0"* ]] || false
}

@test "rust: no Laravel CLI without Laravel Rust" {
  printf '[package]\nname="app"\nedition="2024"\n\n[dependencies]\naxum = "0.8"\n' > "$FAKE_PROJ/Cargo.toml"
  printf '#!/bin/sh\necho "Laravel CLI 0.3.0"\n' > "$FAKE_PROJ/bin/laravel"
  bar_run rust "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Laravel CLI"* ]] || false
}
