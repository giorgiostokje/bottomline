#!/usr/bin/env bats
# Integration tests for the javascript bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "javascript: exits silently when no package.json" {
  bar_run javascript "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "javascript: renders Vue when package.json lists vue" {
  printf '{"dependencies":{"vue":"^3.4.0"}}\n' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Vue"* ]] || false
}

@test "javascript: renders Next.js and suppresses bare React" {
  printf '{"dependencies":{"next":"^14.0.0","react":"^18.0.0"}}\n' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Next.js"* ]] || false
  [[ "$BAR_OUTPUT" != *" React"* ]] || false
}

@test "javascript: TypeScript renders in the runtime slot, before package manager and frameworks" {
  printf '{"dependencies":{"react":"^18.0.0"},"devDependencies":{"typescript":"^5.0.0"}}\n' > "$FAKE_PROJ/package.json"
  printf '20\n' > "$FAKE_PROJ/.nvmrc"
  touch "$FAKE_PROJ/package-lock.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Node"*"TypeScript"*"npm"*"React"* ]] || false
}

@test "javascript: renders TypeScript" {
  printf '{"devDependencies":{"typescript":"^5.0.0"}}\n' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"TypeScript"* ]] || false
}

@test "javascript: renders Nuxt and suppresses bare Vue" {
  printf '{"dependencies":{"nuxt":"^3.0.0","vue":"^3.4.0"}}\n' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Nuxt"* ]] || false
  [[ "$BAR_OUTPUT" != *" Vue"* ]] || false
}

@test "javascript: renders Node version from .nvmrc" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '20.11.0\n' > "$FAKE_PROJ/.nvmrc"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"20"* ]] || false
}

@test "javascript: renders pnpm when pnpm-lock.yaml present" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf 'lockfileVersion: 9\n' > "$FAKE_PROJ/pnpm-lock.yaml"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"pnpm"* ]] || false
}

@test "javascript: renders yarn when yarn.lock present" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '# yarn lockfile v1\n' > "$FAKE_PROJ/yarn.lock"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"yarn"* ]] || false
}

@test "javascript: renders Vitest when in package.json" {
  printf '%s\n' '{"name":"x","devDependencies":{"vitest":"^1.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Vitest"* ]] || false
}

@test "javascript: renders Playwright alongside Vitest (different tiers)" {
  printf '%s\n' '{"name":"x","devDependencies":{"vitest":"^1.0.0","@playwright/test":"^1.40.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Vitest"* ]] || false
  [[ "$BAR_OUTPUT" == *"Playwright"* ]] || false
}

@test "javascript: renders Tailwind when in deps" {
  printf '%s\n' '{"name":"x","devDependencies":{"tailwindcss":"^3.4.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Tailwind"* ]] || false
}

@test "javascript: renders ESLint when in deps" {
  printf '%s\n' '{"name":"x","devDependencies":{"eslint":"^9.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ESLint"* ]] || false
}

@test "javascript: renders Prettier when .prettierrc present" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '{"singleQuote": true}\n' > "$FAKE_PROJ/.prettierrc"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Prettier"* ]] || false
}

@test "javascript: renders Biome when biome.json present" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '{"$schema":"https://biomejs.dev/schemas/1.5.0/schema.json"}\n' > "$FAKE_PROJ/biome.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Biome"* ]] || false
}

@test "javascript: renders Node version from .node-version file" {
  printf '18.20.0\n' > "$FAKE_PROJ/.node-version"
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"18"* ]] || false
}

@test "javascript: renders Node version from engines.node in package.json" {
  printf '{"engines":{"node":">=20.0.0"}}\n' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"20"* ]] || false
}

@test "javascript: npm detected from package-lock.json" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '{"lockfileVersion":3}\n' > "$FAKE_PROJ/package-lock.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"npm"* ]] || false
}

@test "javascript: bun detected from bun.lockb" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '' > "$FAKE_PROJ/bun.lockb"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"bun"* ]] || false
}

@test "javascript: Jest detected from package.json deps" {
  printf '%s\n' '{"devDependencies":{"jest":"^29.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Jest"* ]] || false
}

@test "javascript: Cypress detected from package.json deps" {
  printf '%s\n' '{"devDependencies":{"cypress":"^13.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Cypress"* ]] || false
}

@test "javascript: ESLint detected from config file (.eslintrc.json)" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '{}' > "$FAKE_PROJ/.eslintrc.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ESLint"* ]] || false
}

@test "javascript: Prettier detected from package.json dep" {
  printf '%s\n' '{"devDependencies":{"prettier":"^3.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Prettier"* ]] || false
}

@test "javascript: Biome detected from package.json dep" {
  printf '%s\n' '{"devDependencies":{"@biomejs/biome":"^1.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Biome"* ]] || false
}

@test "javascript: SolidJS detected from solid-js dep" {
  printf '%s\n' '{"dependencies":{"solid-js":"^1.8.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SolidJS"* ]] || false
}

@test "javascript: Preact detected from preact dep" {
  printf '%s\n' '{"dependencies":{"preact":"^10.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Preact"* ]] || false
}

@test "javascript: Express detected from express dep" {
  printf '%s\n' '{"dependencies":{"express":"^4.18.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Express"* ]] || false
}

@test "javascript: Fastify detected from fastify dep" {
  printf '%s\n' '{"dependencies":{"fastify":"^4.25.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Fastify"* ]] || false
}

@test "javascript: NestJS detected from @nestjs/core dep" {
  printf '%s\n' '{"dependencies":{"@nestjs/core":"^10.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"NestJS"* ]] || false
}

@test "javascript: Hono detected from hono dep" {
  printf '%s\n' '{"dependencies":{"hono":"^3.11.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Hono"* ]] || false
}

@test "javascript: NestJS suppresses Express" {
  printf '%s\n' '{"dependencies":{"@nestjs/core":"^10.0.0","express":"^4.18.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"NestJS"* ]] || false
  [[ "$BAR_OUTPUT" != *"Express"* ]] || false
}

@test "javascript: shadcn/ui detected from components.json" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '{"style":"default"}\n' > "$FAKE_PROJ/components.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"shadcn/ui"* ]] || false
}

@test "javascript: TanStack Query detected from @tanstack/react-query dep" {
  printf '%s\n' '{"dependencies":{"@tanstack/react-query":"^5.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"TanStack Query"* ]] || false
}

@test "javascript: tRPC detected from @trpc/server dep" {
  printf '%s\n' '{"dependencies":{"@trpc/server":"^10.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"tRPC"* ]] || false
}

@test "javascript: tRPC detected from @trpc/client dep" {
  printf '%s\n' '{"dependencies":{"@trpc/client":"^10.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"tRPC"* ]] || false
}

@test "javascript: Inertia detected from @inertiajs/react dep" {
  printf '%s\n' '{"dependencies":{"@inertiajs/react":"^1.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Inertia"* ]] || false
}

@test "javascript: Inertia detected from @inertiajs/vue3 dep" {
  printf '%s\n' '{"dependencies":{"@inertiajs/vue3":"^1.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Inertia"* ]] || false
}

@test "javascript: Testing Library detected from @testing-library/react dep" {
  printf '%s\n' '{"devDependencies":{"@testing-library/react":"^14.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Testing Library"* ]] || false
}

@test "javascript: Testing Library shown alongside Jest" {
  printf '%s\n' '{"devDependencies":{"jest":"^29.0.0","@testing-library/react":"^14.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Testing Library"* ]] || false
  [[ "$BAR_OUTPUT" == *"Jest"* ]] || false
}

@test "javascript: Storybook detected from storybook dep" {
  printf '%s\n' '{"devDependencies":{"storybook":"^7.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Storybook"* ]] || false
}

@test "javascript: Storybook detected from @storybook/react dep" {
  printf '%s\n' '{"devDependencies":{"@storybook/react":"^7.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Storybook"* ]] || false
}

@test "javascript: Oxlint detected from oxlint dep" {
  printf '%s\n' '{"devDependencies":{"oxlint":"^0.1.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Oxlint"* ]] || false
}

@test "javascript: Prisma detected from prisma dep" {
  printf '%s\n' '{"devDependencies":{"prisma":"^5.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Prisma"* ]] || false
}

@test "javascript: Prisma detected from @prisma/client dep" {
  printf '%s\n' '{"dependencies":{"@prisma/client":"^5.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Prisma"* ]] || false
}

@test "javascript: Drizzle detected from drizzle-orm dep" {
  printf '%s\n' '{"dependencies":{"drizzle-orm":"^0.29.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Drizzle"* ]] || false
}

@test "javascript: MUI detected from @mui/material dep" {
  printf '%s\n' '{"dependencies":{"@mui/material":"^5.15.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"MUI"* ]] || false
}

@test "javascript: DaisyUI shown when Tailwind also present" {
  printf '%s\n' '{"devDependencies":{"daisyui":"^4.0.0","tailwindcss":"^3.4.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"DaisyUI"* ]] || false
}

@test "javascript: DaisyUI suppressed when no Tailwind" {
  printf '%s\n' '{"devDependencies":{"daisyui":"^4.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"DaisyUI"* ]] || false
}

@test "javascript: UnoCSS detected from unocss dep" {
  printf '%s\n' '{"devDependencies":{"unocss":"^0.58.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"UnoCSS"* ]] || false
}

# Byte offset of the first match of $1 in $BAR_OUTPUT (empty when absent).
_pos() { printf '%s' "$BAR_OUTPUT" | grep -bo -- "$1" | head -1 | cut -d: -f1; }

@test "javascript: Bun runtime detected from bun.lock" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '{}\n' > "$FAKE_PROJ/bun.lock"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Bun"* ]] || false
}

@test "javascript: Bun runtime version from .bun-version" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '' > "$FAKE_PROJ/bun.lockb"
  printf '1.1.38\n' > "$FAKE_PROJ/.bun-version"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Bun v1.1.38"* ]] || false
}

@test "javascript: Bun runtime and version from packageManager field" {
  printf '%s\n' '{"name":"x","packageManager":"bun@1.2.3"}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Bun v1.2.3"* ]] || false
}

@test "javascript: no Bun runtime for an npm project" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '{"lockfileVersion":3}\n' > "$FAKE_PROJ/package-lock.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Bun"* ]] || false
}

@test "javascript: Deno project with deno.json and no package.json renders Deno" {
  printf '{"tasks":{}}\n' > "$FAKE_PROJ/deno.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Deno"* ]] || false
}

@test "javascript: Deno detected from deno.jsonc" {
  printf '// c\n{}\n' > "$FAKE_PROJ/deno.jsonc"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Deno"* ]] || false
}

@test "javascript: auto-bar renders for a Deno project without package.json" {
  local proj_dir; proj_dir=$(mktemp -d)
  printf '{}\n' > "$proj_dir/deno.json"
  setup_fake_home
  local json; json=$(printf '{}' | jq --arg d "$proj_dir" '.workspace.current_dir = $d')
  bl_run "$json" '{"auto_bars":{"enabled":true},"segments":{"enabled":[]}}'
  teardown_fake_home
  rm -rf "$proj_dir"
  [[ "$BL_OUTPUT" == *"Deno"* ]] || false
}

@test "javascript: Turborepo detected from turbo.json after package manager" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf 'lockfileVersion: 9\n' > "$FAKE_PROJ/pnpm-lock.yaml"
  printf '{"tasks":{}}\n' > "$FAKE_PROJ/turbo.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Turborepo"* ]] || false
  [ "$(_pos Turborepo)" -gt "$(_pos pnpm)" ]
}

@test "javascript: Turborepo detected from turbo dep" {
  printf '%s\n' '{"devDependencies":{"turbo":"^2.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Turborepo"* ]] || false
}

@test "javascript: Nx detected from nx.json" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '{}\n' > "$FAKE_PROJ/nx.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Nx"* ]] || false
}

@test "javascript: Nx detected from nx dep" {
  printf '%s\n' '{"devDependencies":{"nx":"^20.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Nx"* ]] || false
}

@test "javascript: React Router detected from @react-router/dev and suppresses bare React" {
  printf '%s\n' '{"dependencies":{"react":"^19.0.0","react-router":"^7.0.0"},"devDependencies":{"@react-router/dev":"^7.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"React Router"* ]] || false
  stripped=$(printf '%s' "$BAR_OUTPUT" | sed 's/React Router//g')
  [[ "$stripped" != *"React"* ]] || false
}

@test "javascript: React Router library alone (no @react-router/dev) keeps React" {
  printf '%s\n' '{"dependencies":{"react":"^19.0.0","react-router":"^7.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"React"* ]] || false
  [[ "$BAR_OUTPUT" != *"React Router"* ]] || false
}

@test "javascript: React Router suppresses Vite" {
  printf '%s\n' '{"devDependencies":{"@react-router/dev":"^7.0.0","vite":"^6.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"React Router"* ]] || false
  [[ "$BAR_OUTPUT" != *"Vite"* ]] || false
}

@test "javascript: TanStack Start detected from @tanstack/react-start and suppresses React" {
  printf '%s\n' '{"dependencies":{"react":"^19.0.0","@tanstack/react-start":"^1.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"TanStack Start"* ]] || false
  [[ "$BAR_OUTPUT" != *"React"* ]] || false
}

@test "javascript: TanStack Start detected from @tanstack/start" {
  printf '%s\n' '{"dependencies":{"@tanstack/start":"^1.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"TanStack Start"* ]] || false
}

@test "javascript: Qwik detected from @builder.io/qwik" {
  printf '%s\n' '{"devDependencies":{"@builder.io/qwik":"^1.5.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Qwik"* ]] || false
}

@test "javascript: Elysia detected from elysia dep" {
  printf '%s\n' '{"dependencies":{"elysia":"^1.1.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Elysia"* ]] || false
}

@test "javascript: Koa detected from koa dep" {
  printf '%s\n' '{"dependencies":{"koa":"^2.15.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Koa"* ]] || false
}

@test "javascript: TypeORM detected and ordered after Drizzle" {
  printf '%s\n' '{"dependencies":{"typeorm":"^0.3.0","drizzle-orm":"^0.30.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"TypeORM"* ]] || false
  [ "$(_pos TypeORM)" -gt "$(_pos Drizzle)" ]
}

@test "javascript: Mongoose detected from mongoose dep" {
  printf '%s\n' '{"dependencies":{"mongoose":"^8.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Mongoose"* ]] || false
}

@test "javascript: Kysely detected and ordered after Prisma, before Tailwind" {
  printf '%s\n' '{"dependencies":{"kysely":"^0.27.0","prisma":"^5.0.0","tailwindcss":"^4.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kysely"* ]] || false
  [ "$(_pos Kysely)" -gt "$(_pos Prisma)" ]
  [ "$(_pos Tailwind)" -gt "$(_pos Kysely)" ]
}

# ── Config files at the project root (SIGNAL_DIR subdirectory) ───────────────

@test "javascript: finds ESLint, Prettier, Biome and Turborepo config at the monorepo root" {
  mkdir -p "$FAKE_PROJ/apps/web"
  printf '{"name":"web"}\n' > "$FAKE_PROJ/apps/web/package.json"
  printf '{}\n' > "$FAKE_PROJ/turbo.json"
  printf '{}\n' > "$FAKE_PROJ/biome.json"
  printf 'export default [];\n' > "$FAKE_PROJ/eslint.config.js"
  printf '{}\n' > "$FAKE_PROJ/.prettierrc"
  bar_run javascript "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/apps/web"
  [[ "$BAR_OUTPUT" == *"ESLint"* ]] || false
  [[ "$BAR_OUTPUT" == *"Prettier"* ]] || false
  [[ "$BAR_OUTPUT" == *"Biome"* ]] || false
  [[ "$BAR_OUTPUT" == *"Turbo"* ]] || false
}

# ── Vite+, Oxlint and Oxfmt ───────────────────────────────────────────────────

@test "javascript: Vite+ detected from vite-plus dep, suppresses the Vite it wraps" {
  printf '%s\n' '{"devDependencies":{"vite":"npm:@voidzero-dev/vite-plus-core@0.1.0","vite-plus":"^0.1.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Vite+"* ]] || false
  [[ "$BAR_OUTPUT" != *"Vite "* ]] || false
  [ "$(grep -o 'Vite' <<<"$BAR_OUTPUT" | wc -l | tr -d ' ')" -eq 1 ]
}

@test "javascript: Vite+ version read from node_modules" {
  printf '%s\n' '{"devDependencies":{"vite-plus":"^0.1.0"}}' > "$FAKE_PROJ/package.json"
  mkdir -p "$FAKE_PROJ/node_modules/vite-plus"
  printf '{"version":"0.1.12"}\n' > "$FAKE_PROJ/node_modules/vite-plus/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Vite+ v0.1.12"* ]] || false
}

@test "javascript: Oxfmt detected from oxfmt dep and ordered before Prettier" {
  printf '%s\n' '{"devDependencies":{"oxfmt":"^0.20.0","prettier":"^3.0.0"}}' > "$FAKE_PROJ/package.json"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Oxfmt"* ]] || false
  [ "$(_pos Prettier)" -gt "$(_pos Oxfmt)" ]
}

@test "javascript: Oxlint and Oxfmt detected from their config files" {
  printf '{"name":"x"}\n' > "$FAKE_PROJ/package.json"
  printf '{}\n' > "$FAKE_PROJ/.oxlintrc.json"
  printf '{}\n' > "$FAKE_PROJ/.oxfmtrc.jsonc"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Oxlint"* ]] || false
  [[ "$BAR_OUTPUT" == *"Oxfmt"* ]] || false
}

@test "javascript: Oxlint and Oxfmt TypeScript config files at the monorepo root" {
  mkdir -p "$FAKE_PROJ/apps/web"
  printf '{"name":"web"}\n' > "$FAKE_PROJ/apps/web/package.json"
  printf 'export default {};\n' > "$FAKE_PROJ/oxlint.config.ts"
  printf 'export default {};\n' > "$FAKE_PROJ/oxfmt.config.mts"
  bar_run javascript "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/apps/web"
  [[ "$BAR_OUTPUT" == *"Oxlint"* ]] || false
  [[ "$BAR_OUTPUT" == *"Oxfmt"* ]] || false
}

@test "javascript: Vite+ lint and fmt blocks in vite.config.ts show Oxlint and Oxfmt" {
  printf '%s\n' '{"devDependencies":{"vite-plus":"^0.1.0"}}' > "$FAKE_PROJ/package.json"
  cat > "$FAKE_PROJ/vite.config.ts" <<'EOF'
import { defineConfig } from 'vite-plus';

export default defineConfig({
  lint: { options: { typeAware: true } },
  fmt: {
    singleQuote: true,
  },
});
EOF
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Oxlint"* ]] || false
  [[ "$BAR_OUTPUT" == *"Oxfmt"* ]] || false
}

@test "javascript: Vite+ without lint or fmt blocks shows neither Oxlint nor Oxfmt" {
  printf '%s\n' '{"devDependencies":{"vite-plus":"^0.1.0"}}' > "$FAKE_PROJ/package.json"
  printf "import { defineConfig } from 'vite-plus';\nexport default defineConfig({});\n" > "$FAKE_PROJ/vite.config.ts"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Oxlint"* ]] || false
  [[ "$BAR_OUTPUT" != *"Oxfmt"* ]] || false
}

@test "javascript: lint and fmt blocks in vite.config.ts without Vite+ show nothing" {
  printf '%s\n' '{"devDependencies":{"vite":"^7.0.0"}}' > "$FAKE_PROJ/package.json"
  printf 'export default { lint: {}, fmt: {} };\n' > "$FAKE_PROJ/vite.config.ts"
  printf '  lint: {},\n  fmt: {},\n' >> "$FAKE_PROJ/vite.config.ts"
  bar_run javascript "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Oxlint"* ]] || false
  [[ "$BAR_OUTPUT" != *"Oxfmt"* ]] || false
}
