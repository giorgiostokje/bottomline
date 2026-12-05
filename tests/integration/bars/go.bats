#!/usr/bin/env bats
# Integration tests for the go bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; hide_laravel_cli; }
teardown() { teardown_fake_proj; }

@test "go: exits silently when no go.mod" {
  bar_run go "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "go: renders Go and version from go.mod" {
  printf 'module example.com/app\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Go"* ]] || false
  [[ "$BAR_OUTPUT" == *"1.22"* ]] || false
}

@test "go: renders workspace flag when go.work exists" {
  printf 'module example.com/app\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  touch "$FAKE_PROJ/go.work"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"workspace"* ]] || false
}

@test "go: no workspace flag when go.work absent" {
  printf 'module example.com/app\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"workspace"* ]] || false
}

@test "go: renders gin when in go.mod require" {
  printf 'module x\n\ngo 1.22\n\nrequire github.com/gin-gonic/gin v1.10.0\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Gin"* ]] || false
}

@test "go: renders echo when in go.mod require" {
  printf 'module x\n\ngo 1.22\n\nrequire github.com/labstack/echo/v4 v4.11.0\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Echo"* ]] || false
}

@test "go: renders testify when in go.mod" {
  printf 'module x\n\ngo 1.22\n\nrequire github.com/stretchr/testify v1.9.0\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"testify"* ]] || false
}

@test "go: Ginkgo suppresses testify when both present" {
  printf 'module x\n\ngo 1.22\n\nrequire (\n  github.com/onsi/ginkgo/v2 v2.15.0\n  github.com/stretchr/testify v1.9.0\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Ginkgo"* ]] || false
  [[ "$BAR_OUTPUT" != *"testify"* ]] || false
}

@test "go: renders gorm when in go.mod" {
  printf 'module x\n\ngo 1.22\n\nrequire gorm.io/gorm v1.25.0\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"GORM"* ]] || false
}

@test "go: renders golangci-lint when binary on PATH" {
  printf 'module x\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  printf '#!/bin/sh\necho ok\n' > "$FAKE_PROJ/golangci-lint"
  chmod +x "$FAKE_PROJ/golangci-lint"
  PATH="$FAKE_PROJ:$PATH" bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"golangci-lint"* ]] || false
}

@test "go: renders golangci-lint when config present" {
  printf 'module x\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  printf 'run:\n  timeout: 5m\n' > "$FAKE_PROJ/.golangci.yml"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"golangci-lint"* ]] || false
}

@test "go: renders Cobra when in go.mod" {
  printf 'module x\n\ngo 1.22\n\nrequire github.com/spf13/cobra v1.8.0\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Cobra"* ]] || false
}

@test "go: shows Cobra alongside web framework" {
  printf 'module x\n\ngo 1.22\n\nrequire (\n  github.com/gin-gonic/gin v1.10.0\n  github.com/spf13/cobra v1.8.0\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Gin"*"Cobra"* ]] || false
}

@test "go: renders ent when in go.mod" {
  printf 'module x\n\ngo 1.22\n\nrequire entgo.io/ent v0.14.0\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ent"* ]] || false
}

@test "go: ent appears after GORM" {
  printf 'module x\n\ngo 1.22\n\nrequire (\n  gorm.io/gorm v1.25.0\n  entgo.io/ent v0.14.0\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"GORM"*"ent"* ]] || false
}

@test "go: renders sqlc when sqlc.yaml present" {
  printf 'module x\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  printf 'version: "2"\n' > "$FAKE_PROJ/sqlc.yaml"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"sqlc"* ]] || false
}

@test "go: renders sqlc when sqlc.yml present" {
  printf 'module x\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  printf 'version: "2"\n' > "$FAKE_PROJ/sqlc.yml"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"sqlc"* ]] || false
}

@test "go: renders sqlc when module in go.mod" {
  printf 'module x\n\ngo 1.22\n\nrequire github.com/sqlc-dev/sqlc v1.27.0\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"sqlc"* ]] || false
}

@test "go: sqlc appears after ent" {
  printf 'module x\n\ngo 1.22\n\nrequire (\n  entgo.io/ent v0.14.0\n  github.com/sqlc-dev/sqlc v1.27.0\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ent"*"sqlc"* ]] || false
}

@test "go: renders buf when buf.yaml present" {
  printf 'module x\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  printf 'version: v2\n' > "$FAKE_PROJ/buf.yaml"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"buf"* ]] || false
}

@test "go: renders buf when buf.gen.yaml present" {
  printf 'module x\n\ngo 1.22\n' > "$FAKE_PROJ/go.mod"
  printf 'version: v2\n' > "$FAKE_PROJ/buf.gen.yaml"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"buf"* ]] || false
}

@test "go: buf appears after sqlc" {
  printf 'module x\n\ngo 1.22\n\nrequire github.com/sqlc-dev/sqlc v1.27.0\n' > "$FAKE_PROJ/go.mod"
  printf 'version: v2\n' > "$FAKE_PROJ/buf.yaml"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"sqlc"*"buf"* ]] || false
}

# ── templ / gRPC (slot 3) ────────────────────────────────────────────────────

@test "go: renders templ with version after the web framework" {
  printf 'module x\n\ngo 1.22\n\nrequire (\n  github.com/labstack/echo/v4 v4.11.0\n  github.com/a-h/templ v0.2.771\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Echo"*"templ v0.2.771"* ]] || false
}

@test "go: renders gRPC when a direct dependency" {
  printf 'module x\n\ngo 1.22\n\nrequire google.golang.org/grpc v1.64.0\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"gRPC v1.64.0"* ]] || false
}

@test "go: does not render gRPC when only an indirect dependency" {
  printf 'module x\n\ngo 1.22\n\nrequire (\n  github.com/a-h/templ v0.2.771\n  google.golang.org/grpc v1.64.0 // indirect\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"templ"* ]] || false
  [[ "$BAR_OUTPUT" != *"gRPC"* ]] || false
}

# ── pgx / golang-migrate / goose (slot 6, ORM/DB) ────────────────────────────

@test "go: renders pgx with version after GORM" {
  printf 'module x\n\ngo 1.22\n\nrequire (\n  gorm.io/gorm v1.25.0\n  github.com/jackc/pgx/v5 v5.6.0\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"GORM"*"pgx v5.6.0"* ]] || false
}

@test "go: does not render pgx pulled in indirectly by a GORM driver" {
  printf 'module x\n\ngo 1.22\n\nrequire (\n  gorm.io/gorm v1.25.0\n  github.com/pressly/goose/v3 v3.21.1\n  github.com/jackc/pgx/v5 v5.6.0 // indirect\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"goose"* ]] || false
  [[ "$BAR_OUTPUT" != *"pgx"* ]] || false
}

@test "go: renders goose when in go.mod" {
  printf 'module x\n\ngo 1.22\n\nrequire github.com/pressly/goose/v3 v3.21.1\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"goose v3.21.1"* ]] || false
}

@test "go: renders golang-migrate when in go.mod" {
  printf 'module x\n\ngo 1.22\n\nrequire github.com/golang-migrate/migrate/v4 v4.17.1\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"golang-migrate v4.17.1"* ]] || false
}

@test "go: golang-migrate suppresses goose when both present" {
  printf 'module x\n\ngo 1.22\n\nrequire (\n  github.com/golang-migrate/migrate/v4 v4.17.1\n  github.com/pressly/goose/v3 v3.21.1\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"golang-migrate"* ]] || false
  [[ "$BAR_OUTPUT" != *"goose"* ]] || false
}

# ── BOTTOMLINE_SIGNAL_DIR: config file beside a manifest in a subdirectory ───

@test "go: renders golangci-lint from a config file in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/svc"
  printf 'module x\n\ngo 1.22\n' > "$FAKE_PROJ/svc/go.mod"
  printf 'run:\n  timeout: 5m\n' > "$FAKE_PROJ/svc/.golangci.yml"
  bar_run go "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/svc"
  [[ "$BAR_OUTPUT" == *"golangci-lint"* ]] || false
}

# ── Config files at the project root (SIGNAL_DIR subdirectory) ───────────────

@test "go: finds sqlc and buf config at the project root" {
  mkdir -p "$FAKE_PROJ/svc"
  printf 'module example.com/svc\n\ngo 1.22\n' > "$FAKE_PROJ/svc/go.mod"
  printf 'version: "2"\n' > "$FAKE_PROJ/sqlc.yaml"
  printf 'version: v2\n' > "$FAKE_PROJ/buf.yaml"
  bar_run go "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/svc"
  [[ "$BAR_OUTPUT" == *"sqlc"* ]] || false
  [[ "$BAR_OUTPUT" == *"buf"* || "$BAR_OUTPUT" == *"Buf"* ]] || false
}

# ── Laravel Go and the Laravel CLI ───────────────────────────────────────────

@test "go: renders Laravel Go with version from go.mod" {
  printf 'module app\n\ngo 1.27\n\nrequire (\n  go.laravel.com v0.2.0\n  go.laravel.com/db/sqlite v0.2.0\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel Go v0.2.0"* ]] || false
}

@test "go: Laravel Go wins the framework slot over Gin" {
  printf 'module app\n\ngo 1.27\n\nrequire (\n  github.com/gin-gonic/gin v1.10.0\n  go.laravel.com v0.2.0\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel Go"* ]] || false
  [[ "$BAR_OUTPUT" != *"Gin"* ]] || false
}

@test "go: a Laravel Go driver package alone is not Laravel Go" {
  printf 'module app\n\ngo 1.27\n\nrequire (\n  go.laravel.com/db/sqlite v0.2.0\n)\n' > "$FAKE_PROJ/go.mod"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Laravel Go"* ]] || false
}

@test "go: renders Laravel CLI version after Laravel Go" {
  printf 'module app\n\ngo 1.27\n\nrequire (\n  go.laravel.com v0.2.0\n)\n' > "$FAKE_PROJ/go.mod"
  printf '#!/bin/sh\necho "Laravel CLI 0.3.0"\n' > "$FAKE_PROJ/bin/laravel"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Laravel Go v0.2.0"*"Laravel CLI v0.3.0"* ]] || false
}

@test "go: no Laravel CLI without Laravel Go" {
  printf 'module app\n\ngo 1.27\n\nrequire (\n  github.com/gin-gonic/gin v1.10.0\n)\n' > "$FAKE_PROJ/go.mod"
  printf '#!/bin/sh\necho "Laravel CLI 0.3.0"\n' > "$FAKE_PROJ/bin/laravel"
  bar_run go "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Laravel CLI"* ]] || false
}
