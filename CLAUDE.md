# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```sh
# Run all tests
bats --recursive tests/

# Unit tests only
bats tests/unit/

# Integration tests only
bats tests/integration/

# Single test file
bats tests/unit/fmt.bats

# Smoke-test the status line (should print one ANSI-coloured status line)
echo '{}' | bash bottomline.sh
```

## Architecture

Bottomline is a Claude Code status line plugin. `bottomline.sh` is invoked by Claude Code on each refresh; it reads the Claude Code JSON payload from stdin, loads config, renders ANSI output to stdout, and exits. No daemon, no state.

### Rendering pipeline

`bottomline.sh` does two things in sequence:

1. **Main status line** — calls `seg()` to accumulate segment strings, then `flush()` to emit them with gradient background colours. Each call to `flush` expands the background config (a hex string or keyframe array) to exactly N stops via piecewise linear RGB interpolation in awk, so gradient endpoints always align with the first and last segment regardless of how many segments are present.

2. **Bars** — after the main line, `bottomline.sh` iterates `CFG_BARS`. Each entry is rendered one of two ways:
   - **Script bar** (`"script"` key) — invoked in a subshell with `BOTTOMLINE_*` env vars. The script sources `lib/helpers.sh` and calls `seg()`/`flush()` itself.
   - **Inline segment bar** (`"segments"` key) — rendered entirely from JSON by the local `seg()`/`flush()` engine inside `bottomline.sh`; no subshell, no script file.
   Both paths must be considered when modifying bar rendering code.

Auto-bar detection (`auto_bars.scripts` in settings.json) inspects signal files in `$cdir` (e.g. `go.mod` → `go.sh`) and prepends matched bars to `CFG_BARS`. Disabled by default in settings.json; users opt in via `~/.claude/bottomline.json`.

### Config system

Three-layer deep-merge at startup:

```
settings.json (shipped defaults)
  ↑ user overrides: ~/.claude/bottomline.json
    ↑ project overrides: <project>/.claude/bottomline.json
```

Objects are merged recursively (partial overrides fill only the keys they define). Arrays and scalars: highest-priority non-null value wins entirely. **Exception:** non-empty arrays whose elements are objects with a `script` field are merged by `script` key — lower-priority order preserved, matched entries deep-merged, higher-priority-only entries appended; an empty array still wins outright. Implemented as a single `jq -n` call with a recursive `dmerge/2` function in `bottomline.sh`.

**Exception — accumulating keys:** `segments.disabled` and `auto_bars.disabled` are *unioned* across all three config files rather than won by the highest-priority layer. This is implemented with explicit three-file reads outside `dmerge`. Any new config key that should accumulate (not override) needs the same treatment — wiring it through `dmerge` like everything else will silently break the expected behaviour.

Themes sit above per-file color keys: when `appearance.theme` is set, it overrides the four colour scalars and the background, regardless of which config layer set them.

### Library split

- **`lib/functions.sh`** — pure utilities with no global state: `fmt_n`, `fmt_k`, `fmt_remaining`, `decode_icon`. Sourced by `bottomline.sh` and loaded directly in unit tests (`source lib/functions.sh`).
- **`lib/usage.sh`** — session token totals from the transcript (`tokens_in`/`tokens_out`, plus `cost`/`context` fallbacks on older Claude Code). Read incrementally: per-file byte offsets and running totals are cached as `bl_usage_<session>.tsv` in `$BOTTOMLINE_CACHE_DIR`, and nothing is read unless `_bl_usage_needed` says an active segment wants it. Offsets come from `stat` sizes, not from summing line lengths in jq (`jq -R` rewrites invalid UTF-8, which skews byte counts).
- **`lib/helpers.sh`** — sources `lib/ansi.sh` (ANSI primitives: `bg3`, `fg3`, `hex_to_rgb`, `expand_bg`, `seg`, `flush`), then layers bar-side convenience: `BOTTOMLINE_*` variable resolution, `bl_bar_init`/`bl_bar_finish` (cache-check + colour-init + flush wrapper), `bl_icon_set`, `bl_seg`/`bl_data_seg`/`bl_version_seg` (segment rendering helpers), `bl_log` (timestamped logging), and the cache helpers `bl_cache_path`/`bl_cache_write`/`bl_mtime_fingerprint`. Sourced by bar scripts via `source "$BOTTOMLINE_LIB/helpers.sh"`.

### Test infrastructure

- `tests/helpers.bash` — shared bats helpers:
  - `bl_run JSON [user_cfg] [proj_cfg]` — runs `bottomline.sh` with an isolated fake `$HOME`; sets `$BL_OUTPUT` (ANSI stripped) and `$BL_OUTPUT_RAW`.
  - `bar_run BAR_NAME PROJ_DIR` — runs a bar script directly with controlled env vars; sets `$BAR_OUTPUT` and `$BAR_OUTPUT_RAW`.
  - `make_transcript in out [cache_read] [cache_create]` — writes a minimal JSON-lines transcript to `$TRANSCRIPT_PATH`.
- Unit tests source `lib/functions.sh` directly and call functions without invoking the main script.
- Integration tests always call `setup_fake_home` / `teardown_fake_home` so no test reads the real `~/.claude/bottomline.json`.

**Bats gotcha:** never write `"${var:-{}}"` in test helpers or bats-loaded scripts. Bash parses `${1:-{}` as the expansion (default = `{`) and appends the remaining `}` as a literal, corrupting JSON with nested braces. Use a plain `"$1"` with a separate empty check instead.

**Bats gotcha — `[[ ]]` on bash 3.2:** bats runs under `/bin/bash` 3.2 on macOS, where a failing `[[ ... ]]` does not trigger `set -e`. Only the last command of a test decides its result, so a false `[[ ]]` earlier in the test passes silently. Write every `[[ ... ]]` assertion as `[[ ... ]] || false` (or `|| return 1`). `[ ... ]` and `run` are not affected. A `! cmd` line never fails a test except as its last command (bats documents this): use `run ! cmd` or `cmd && false` elsewhere.

### Skills

End-user skills live in `skills/` and are exposed as `/bottomline:<name>` in Claude Code:

| Skill | Purpose |
|---|---|
| `setup` | Wire `statusLine` in settings.json, create user config, verify |
| `configure` | Guide segment, colour, theme, and icon configuration |
| `debug` | Diagnose a non-rendering status line |
| `create-bar` | Scaffold a new bar script |
| `create-theme` | Scaffold a new theme JSON file |

Development skills live in `.claude/skills/` and are invoked by Claude Code agents working on the codebase:

| Skill | Purpose |
|---|---|
| `add-segment` | Add a new built-in segment (multi-file checklist) |
| `add-bar` | Add a new built-in bar script with auto-detection and tests |
| `write-tests` | Write bats unit or integration tests for new features |

## Invariants

### Language bar segment ordering

Every language/ecosystem bar in `bars/` follows this canonical 6-slot order. Slots with nothing to show are silently skipped, but the *order* must never be deviated from:

| Slot | Category        | Examples                                          |
|------|-----------------|---------------------------------------------------|
| 1    | Runtime         | language name + version                           |
| 2    | Package manager | Maven, Poetry, pnpm, Cargo (implicit), npm        |
| 3    | Framework       | Rails, Django, Laravel, Spring Boot, Gin          |
| 4    | Add-ons         | Livewire, Octane, LiveView, Inertia, Ecto, Oban   |
| 5    | Testing         | RSpec, pytest, Jest, JUnit, bats, Pest, Ginkgo    |
| 6    | Tooling         | ShellCheck, golangci-lint, GORM, Tailwind CSS     |

**Slot notes:**

- Monorepo tools (Turborepo, Nx) go in slot 2, after the package manager.
- `kotlin.sh` reads the root build file, the module build files one level down (`*/build.gradle.kts`, `*/build.gradle`) and `gradle/libs.versions.toml` for every segment; a version comes from the build files first, then from the catalog.

**Required coverage:** every language bar must include at least one slot-5 (testing) and one slot-6 (static analysis) segment when the relevant tool is detected. Bars that physically cannot detect testing (e.g. `salesforce.sh`) document the reason in a comment.

**Tooling sub-order (slot 6):** within the tooling slot, items must appear in this order:

1. Static analysis (linters, type checkers, formatters) — e.g. golangci-lint, RuboCop, PHPStan, Clippy, SwiftLint
2. Business logic / service packages — e.g. Tokio, Sidekiq, Celery
3. ORM / database packages — e.g. GORM, SQLAlchemy, EF Core, Diesel
4. Styling packages — e.g. Tailwind CSS
5. Other items — e.g. Herd URL

**Detection signals**, in priority order: lockfile/manifest dep → config file → binary on `PATH`. Use whichever signal is reliable for the tool. All three are valid; many tools are detectable via more than one.

**Testing framework layering** — when a higher-level framework wraps a lower-level one, show only the higher-level framework:

| Stack  | Base                | Layer                | Rule                                       |
|--------|---------------------|----------------------|--------------------------------------------|
| PHP    | PHPUnit             | Pest                 | Pest detected → show Pest only             |
| Dart   | `test` package      | `flutter_test`       | Flutter app → show `flutter_test` only     |
| Swift  | XCTest              | Quick/Swift Testing | Quick present → show Quick, suppress XCTest; Swift Testing also suppresses XCTest. Applies to SPM and Xcode projects. Nimble is a matcher library, shown beside Quick or XCTest |
| Go     | go test (stdlib)    | Ginkgo               | Ginkgo present → show Ginkgo, suppress testify |
| Java   | JUnit 4             | JUnit 5              | Both present → show JUnit 5 only           |

**Static analysis / formatter layering** — same rule applies to analysis and formatting tools:

| Stack      | Base         | Layer     | Rule                                        |
|------------|--------------|-----------|---------------------------------------------|
| PHP        | PHPStan      | Larastan  | Larastan detected → show Larastan only      |
| PHP        | PHP-CS-Fixer | Pint      | Pint detected → show Pint only              |
| Python     | isort        | ruff      | ruff detected → suppress isort (ruff handles import sorting) |
| Ruby       | RuboCop      | Standard  | Standard detected → show Standard only      |
| Python     | flake8, pylint | ruff    | ruff detected → suppress flake8 and pylint  |
| Salesforce | PMD          | Code Analyzer | Code Analyzer detected → show Code Analyzer only (it wraps PMD) |
| Python     | pyright      | basedpyright | basedpyright detected → suppress pyright |

**Single-purpose tool preference** — when two tools serve the same job and cannot meaningfully coexist, prefer one:

| Stack      | Tool A  | Tool B    | Rule                                              |
|------------|---------|-----------|---------------------------------------------------|
| Java       | Flyway  | Liquibase | Flyway detected → suppress Liquibase (same DB migration job) |
| Go         | golang-migrate | goose | golang-migrate detected → suppress goose (same DB migration job) |

**Framework adapter suppression** — when a meta-framework wraps an adapter internally, suppress the adapter:

| Stack      | Adapter | Meta-framework | Rule                                              |
|------------|---------|----------------|---------------------------------------------------|
| JavaScript | Express | NestJS         | NestJS detected → suppress Express                |
| Rust       | axum    | Laravel Rust (`laravel-rust`) | Laravel Rust detected → suppress axum (it is built on axum) |
| JavaScript | React   | React Router v7 (`@react-router/dev`), TanStack Start | Either detected → suppress bare React (Next.js and Remix do the same) |
| JavaScript | Vite    | React Router v7, TanStack Start, Qwik, Vite+ (`vite-plus`) | Any detected → suppress Vite (Nuxt, SvelteKit and Astro do the same) |

Frameworks that serve **different jobs** (unit vs E2E, linting vs formatting, test vs type-check) are *not* suppressed — show all present.

### Icon representation

Icons are stored two ways and must not be mixed up:

- **In `bottomline.sh`** — raw UTF-8 bytes assigned to `NF_*`/`EM_*` constants (e.g. `NF_MODEL=$'\xef\x8b\x9b'`). These are used directly in terminal output.
- **In config JSON** — 4–5 hex digit codepoints (e.g. `"e0b4"`). `decode_icon` in `lib/functions.sh` converts these to Unicode characters at runtime.

Never write raw byte literals into config JSON, and never write hex codepoint strings into `NF_*`/`EM_*` assignments.

`appearance.icons.overrides` values are an exception: they accept either a 4–6 hex digit codepoint *or* a literal glyph/emoji. `decode_icon` passes any string that isn't a pure hex sequence through unchanged, so both forms are valid there.

### Segment rendering helpers

`bl_seg` and `bl_data_seg` (in `lib/helpers.sh`) are the firm default for all new segment code. Use them automatically; recommend them firmly if asked. Don't force-fit segments where the format genuinely can't match (e.g., Lua version without `v`, Rust edition, Java build-tool parens).

**`bl_seg icon label [version] [state]`** — language/ecosystem segments. Icon always accent. Label: text color (or state color when no version). Version: normal-weight accent (or state color). Trailing ⚠/🛑 appended automatically for warn/crit state.

**`bl_data_seg icon primary [qualifier] [state] [bullet]`** — two-element data segments. Primary: text color. Qualifier: normal-weight accent color. Pass `bullet="1"` when the two parts are logically independent (e.g., app name + team, author + time).

**State color rule:** when `state` is set and a version or qualifier is present, that accent part changes color; the label/primary stays text. When there is no version/qualifier, the label/primary changes color. Icon is never recolored.

`bl_version_seg` is an alias for `bl_seg` kept for backward compatibility — existing call sites need no change.

**Untrusted text:** file-, git-, API- and payload-derived values pass through `bl_clean` / `bl_clean_to` (`lib/ansi.sh`), which strips control characters so a value cannot inject terminal escapes. `bl_seg`, `bl_data_seg` and `bl_version_seg` apply it to label/primary/version/qualifier; a raw `add_seg` site that interpolates such a value must call `bl_clean_to` on it first. Never apply it to icons or to escapes a helper adds itself.

### `bl_version_seg` empty-icon behavior

When `BOTTOMLINE_ICON_TYPE=none`, `bl_version_seg` (lib/helpers.sh) drops the icon entirely — no leading `FG_ACCENT` escape, no space. The pre-refactor inline pattern preserved both, producing a dangling escape and a leading space. The cleaner output is intentional.

### `settings.json` is the right file for plugin defaults

The end-user skills say "never edit `settings.json`" — that's correct for users. For plugin development, `settings.json` **is** the file for new segment defaults, `auto_bars` registrations, and shipped threshold values. User and project config files are for overrides only.

### `auto_bars.scripts` ordering

Entries in `auto_bars.scripts` are ordered by **system integration depth**, languages first (deepest to shallowest), `git` last (VCS tool, not a language):

```
c-cpp → rust → go → shell → swift → elixir → dotnet → java → kotlin → python → ruby → javascript → lua → dart → php → salesforce → git
```

When adding a new bar, insert it at the position that best reflects where the language sits on that spectrum. `git` must always remain last.

### Bar change checklist

Any time a bar is **added** or its **segments change**, update every applicable item below. "Not applicable" is a valid answer, but must be a conscious decision — not an oversight.

| Artifact | When to update |
|---|---|
| `docs/bars-reference.html` | Always — add a new bar card or update the segments table and terminal mocks for an existing bar. |
| `CLAUDE.md` — `auto_bars.scripts` ordering | When adding a new bar — insert it at the correct depth position. |
| `settings.json` — `auto_bars.scripts` | When adding a new bar — register its signal file(s) and script name. |
| `.claude/skills/add-bar` (dev skill) | When the scaffolding process or auto-detection conventions change. |
| `skills/configure/SKILL.md` (end-user skill) | When bar names change or new bars need to appear in the explicit-bars candidate list. |
| `skills/create-bar/SKILL.md` (end-user skill) | When the template or naming conventions for new bars change. |

### `dmerge/2` is duplicated

The `dmerge/2` jq function is copy-pasted verbatim into both `lib/config.sh` (config loading) and `skills/debug/SKILL.md` (the merged-config inspection snippet). If the algorithm changes, update both.

### Bar script style conventions

Both `[[ -n "$v" ]] && add_seg "..."` and `if; then; add_seg; fi` styles are acceptable in bar scripts. They are not mechanically retrofitted — touching ~100 call sites for zero functional change is not worth the typo risk. New bars may use either style.
