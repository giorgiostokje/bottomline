#!/usr/bin/env bash
# Bottomline bar: JavaScript / Node.js ecosystem bar
# Renders when the project contains a package.json, or a Deno config/lockfile.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0
SIGNAL_DIR="${BOTTOMLINE_SIGNAL_DIR:-$PROJ}"

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

bl_bar_init javascript "#f5f0c8" "#f7df1e" '["#1c1a00","#2d2b00"]' \
  "$SIGNAL_DIR/package.json" "$SIGNAL_DIR/package-lock.json" \
  "$SIGNAL_DIR/pnpm-lock.yaml" "$SIGNAL_DIR/yarn.lock" \
  "$SIGNAL_DIR/bun.lockb" "$SIGNAL_DIR/bun.lock" "$SIGNAL_DIR/.bun-version" \
  "$SIGNAL_DIR/deno.json" "$SIGNAL_DIR/deno.jsonc" "$SIGNAL_DIR/deno.lock" \
  "$SIGNAL_DIR/turbo.json" "$SIGNAL_DIR/nx.json" "$PROJ/turbo.json" "$PROJ/nx.json"

has_deno=false
[[ -f "$SIGNAL_DIR/deno.json" || -f "$SIGNAL_DIR/deno.jsonc" || -f "$SIGNAL_DIR/deno.lock" ]] && has_deno=true
[[ ! -f "$SIGNAL_DIR/package.json" ]] && ! $has_deno && exit 0

bl_icon_set IC_REACT    $'\xee\x9e\xba' '⚛'   # U+E7BA  nf-dev-react
bl_icon_set IC_NEXT     $'\xee\x9f\x8a' '▲'   # U+E7CA  nf-dev-nextjs
bl_icon_set IC_RN       $'\xee\x9e\xba' '📱'  # U+E7BA  nf-dev-react  (React Native)
bl_icon_set IC_EXPO     $'\xef\x84\xb5' '📱'  # U+F135  nf-fa-rocket
bl_icon_set IC_VUE      $'\xee\x9e\xa8' '💚'  # U+E7A8  nf-dev-vuejs
bl_icon_set IC_NUXT     $'\xee\x9e\xa8' '💚'  # U+E7A8  nf-dev-vuejs  (no dedicated Nuxt glyph)
bl_icon_set IC_SVELTE   $'\xee\x9f\xab' '🧡'  # U+E7EB  nf-dev-svelte
bl_icon_set IC_SVELTEKIT $'\xee\x9f\xab' '🧡' # U+E7EB  nf-dev-svelte
bl_icon_set IC_SOLID    $'\xef\x84\xb5' '⬡'   # U+F135  nf-fa-rocket  (SolidJS)
bl_icon_set IC_VITE     $'\xef\x83\xa7' '⚡'  # U+F0E7  nf-fa-bolt
bl_icon_set IC_ANGULAR  $'\xee\x9d\x93' '🔴'  # U+E753  nf-dev-angularjs
bl_icon_set IC_ASTRO    $'\xef\x84\xb5' '🚀'  # U+F135  nf-fa-rocket
bl_icon_set IC_REMIX    $'\xef\x84\xa1' '♻'   # U+F121  nf-fa-code
bl_icon_set IC_ELECTRON $'\xee\x9d\x8a' '⚡'  # U+E74A  nf-dev-electron
bl_icon_set IC_WEB      $'\xef\x83\xac' '🌐'  # U+F0AC  nf-fa-globe
bl_icon_set IC_NEST     $'\xef\x83\xac' '🐈'  # U+F0AC  nf-fa-globe  (NestJS)
bl_icon_set IC_TS       $'\xee\x98\xa8' '🔷'  # U+E628  nf-seti-typescript
bl_icon_set IC_NODE     $'\xee\x9c\x98' '🟢'  # U+E718  nf-seti-nodejs
bl_icon_set IC_BUN      $'\xee\x9d\xaf' '🥟'  # U+E76F  nf-dev-bun
bl_icon_set IC_DENO     $'\xee\x9f\x80' '🦕'  # U+E7C0  nf-dev-denojs
bl_icon_set IC_PKG      $'\xef\x92\xae' '📦'  # U+F4AE  nf-mdi-package
bl_icon_set IC_TEST     $'\xef\x81\x80' '🧪'  # U+F040  nf-fa-pencil
bl_icon_set IC_CSS      $'\xee\x9d\x89' '🎨'  # U+E749  nf-dev-css3
bl_icon_set IC_LINT     $'\xef\x80\x8c' '✓'   # U+F00C  nf-fa-check
bl_icon_set IC_FMT      $'\xef\x80\xb1' '🖋'  # U+F031  nf-fa-font
bl_icon_set IC_DB       $'\xef\x87\x80' '🗄'  # U+F1C0  nf-fa-database


# ── Node version (priority: .nvmrc → .node-version → engines.node) ────────────
node_version=''
if [[ -f "$SIGNAL_DIR/.nvmrc" ]]; then
  node_version=$(awk '/^[0-9]|^v[0-9]/{gsub(/^v/,""); print; exit}' "$SIGNAL_DIR/.nvmrc" 2>/dev/null)
elif [[ -f "$SIGNAL_DIR/.node-version" ]]; then
  node_version=$(awk '/^[0-9]|^v[0-9]/{gsub(/^v/,""); print; exit}' "$SIGNAL_DIR/.node-version" 2>/dev/null)
elif [[ -f "$SIGNAL_DIR/package.json" ]]; then
  node_version=$(jq -r '.engines.node // empty' "$SIGNAL_DIR/package.json" 2>/dev/null | sed 's/[^0-9.]//g')
fi

# ── Bun runtime (bun.lock / bun.lockb / packageManager "bun@x") ───────────────
# Version priority: .bun-version → packageManager "bun@x".
pkg_manager_field=''
[[ -f "$SIGNAL_DIR/package.json" ]] && \
  pkg_manager_field=$(jq -r '.packageManager // empty' "$SIGNAL_DIR/package.json" 2>/dev/null)
has_bun=false bun_version=''
[[ -f "$SIGNAL_DIR/bun.lockb" || -f "$SIGNAL_DIR/bun.lock" || "$pkg_manager_field" == bun@* ]] && has_bun=true
if $has_bun; then
  if [[ -f "$SIGNAL_DIR/.bun-version" ]]; then
    bun_version=$(awk '/^[0-9]|^v[0-9]/{gsub(/^v/,""); print; exit}' "$SIGNAL_DIR/.bun-version" 2>/dev/null)
  fi
  if [[ -z "$bun_version" && "$pkg_manager_field" == bun@* ]]; then
    bun_version="${pkg_manager_field#bun@}"
    bun_version="${bun_version%%+*}"
  fi
fi

# ── Package manager (lockfile-driven) ─────────────────────────────────────────
pkg_mgr=''
if [[ -f "$SIGNAL_DIR/pnpm-lock.yaml" ]]; then
  pkg_mgr='pnpm'
elif [[ -f "$SIGNAL_DIR/yarn.lock" ]]; then
  pkg_mgr='yarn'
elif [[ -f "$SIGNAL_DIR/bun.lockb" || -f "$SIGNAL_DIR/bun.lock" ]]; then
  pkg_mgr='bun'
elif [[ -f "$SIGNAL_DIR/package-lock.json" ]]; then
  pkg_mgr='npm'
elif [[ "$pkg_manager_field" == bun@* ]]; then
  pkg_mgr='bun'
fi

# Returns the installed version from node_modules, or empty if not found.
npm_version() {
  local vf="$SIGNAL_DIR/node_modules/${1}/package.json"
  [[ -f "$vf" ]] && jq -r '.version // empty' "$vf" 2>/dev/null || printf ''
}

# Parse package.json once — collect all dependency keys in a single jq pass.
pkg="$SIGNAL_DIR/package.json"
has_react=false   has_next=false    has_rn=false      has_expo=false
has_vue=false     has_nuxt=false
has_svelte=false  has_sveltekit=false
has_solid=false   has_preact=false
has_vite=false    has_angular=false
has_ts=false      has_astro=false
has_remix=false   has_electron=false
has_express=false has_fastify=false has_nest=false    has_hono=false
has_shadcn=false  has_tanstack_query=false has_trpc=false has_inertia=false
has_jest=false has_vitest=false has_playwright=false has_cypress=false
has_testing_library=false has_storybook=false
has_tailwind=false has_eslint=false has_prettier=false has_biome=false
has_oxlint=false  has_oxfmt=false   has_vite_plus=false
has_prisma=false  has_drizzle=false
has_mui=false     has_daisyui=false has_unocss=false
has_turbo=false   has_nx=false
has_react_router=false has_tanstack_start=false tanstack_start_pkg='' has_qwik=false
has_elysia=false  has_koa=false
has_typeorm=false has_mongoose=false has_kysely=false

while IFS= read -r dep; do
  case "$dep" in
    react)            has_react=true     ;;
    next)             has_next=true      ;;
    react-native)     has_rn=true        ;;
    expo)             has_expo=true      ;;
    vue)              has_vue=true       ;;
    nuxt)             has_nuxt=true      ;;
    svelte)           has_svelte=true    ;;
    @sveltejs/kit)    has_sveltekit=true ;;
    solid-js)         has_solid=true     ;;
    preact)           has_preact=true    ;;
    vite)             has_vite=true      ;;
    vite-plus)        has_vite_plus=true ;;
    @angular/core)    has_angular=true   ;;
    typescript)       has_ts=true        ;;
    astro)            has_astro=true     ;;
    @remix-run/react) has_remix=true     ;;
    @remix-run/node)  has_remix=true     ;;
    @react-router/dev) has_react_router=true ;;
    @tanstack/react-start) has_tanstack_start=true; tanstack_start_pkg=$dep ;;
    @tanstack/start)  has_tanstack_start=true; tanstack_start_pkg=${tanstack_start_pkg:-$dep} ;;
    @builder.io/qwik) has_qwik=true      ;;
    elysia)           has_elysia=true    ;;
    koa)              has_koa=true       ;;
    turbo)            has_turbo=true     ;;
    nx)               has_nx=true        ;;
    typeorm)          has_typeorm=true   ;;
    mongoose)         has_mongoose=true  ;;
    kysely)           has_kysely=true    ;;
    electron)         has_electron=true  ;;
    express)          has_express=true   ;;
    fastify)          has_fastify=true   ;;
    @nestjs/core)     has_nest=true      ;;
    hono)             has_hono=true      ;;
    @tanstack/react-query) has_tanstack_query=true ;;
    @trpc/server)     has_trpc=true      ;;
    @trpc/client)     has_trpc=true      ;;
    @inertiajs/react) has_inertia=true   ;;
    @inertiajs/vue3)  has_inertia=true   ;;
    jest)             has_jest=true      ;;
    vitest)           has_vitest=true    ;;
    '@playwright/test') has_playwright=true ;;
    cypress)          has_cypress=true   ;;
    storybook)        has_storybook=true ;;
    @storybook/react) has_storybook=true ;;
    @storybook/vue3)  has_storybook=true ;;
    @storybook/svelte) has_storybook=true ;;
    oxlint)           has_oxlint=true    ;;
    oxfmt)            has_oxfmt=true     ;;
    prisma)           has_prisma=true    ;;
    @prisma/client)   has_prisma=true    ;;
    drizzle-orm)      has_drizzle=true   ;;
    tailwindcss)      has_tailwind=true  ;;
    eslint)           has_eslint=true    ;;
    prettier)         has_prettier=true  ;;
    '@biomejs/biome') has_biome=true     ;;
    @mui/material)    has_mui=true       ;;
    daisyui)          has_daisyui=true   ;;
    unocss)           has_unocss=true    ;;
  esac
done < <(jq -r '((.dependencies // {}) + (.devDependencies // {})) | keys[]' "$pkg" 2>/dev/null)

# Config-file fallbacks
# Beside package.json, or at the project root (a monorepo keeps them there).
if ! $has_eslint; then bl_config_file .eslintrc .eslintrc.js .eslintrc.cjs .eslintrc.json eslint.config.js eslint.config.mjs && has_eslint=true; fi
if ! $has_prettier; then bl_config_file .prettierrc .prettierrc.json .prettierrc.js prettier.config.js && has_prettier=true; fi
if ! $has_biome; then bl_config_file biome.json && has_biome=true; fi
if ! $has_oxlint; then bl_config_file .oxlintrc.json .oxlintrc.jsonc oxlint.config.ts oxlint.config.mts && has_oxlint=true; fi
if ! $has_oxfmt; then bl_config_file .oxfmtrc.json .oxfmtrc.jsonc oxfmt.config.ts oxfmt.config.mts && has_oxfmt=true; fi
# Vite+ runs Oxlint (vp lint) and Oxfmt (vp fmt) from the lint and fmt blocks of vite.config.*.
if $has_vite_plus; then
  _vite_cfg=$(bl_config_path vite.config.ts vite.config.mts vite.config.js vite.config.mjs) || _vite_cfg=''
  if [[ -n "$_vite_cfg" ]]; then
    grep -Eq '^[[:space:]]*lint[[:space:]]*:' "$_vite_cfg" 2>/dev/null && has_oxlint=true
    grep -Eq '^[[:space:]]*fmt[[:space:]]*:' "$_vite_cfg" 2>/dev/null && has_oxfmt=true
  fi
fi
bl_config_file turbo.json && has_turbo=true
bl_config_file nx.json && has_nx=true
[[ -f "$SIGNAL_DIR/components.json" ]] && has_shadcn=true
_testing_lib_dep=$(jq -r '((.dependencies // {}) + (.devDependencies // {})) | keys[] | select(startswith("@testing-library/"))' "$pkg" 2>/dev/null | head -1)
[[ -n "$_testing_lib_dep" ]] && has_testing_library=true

# Build a segment with icon, label, and optional version from node_modules.
js_seg() {
  local icon="$1" label="$2" pkg_name="$3"
  local version=''
  [[ -n "$pkg_name" ]] && version=$(npm_version "$pkg_name")
  bl_seg "$icon" "$label" "$version"
}

# Slot 1: Runtime
[[ -n "$node_version" ]] && bl_seg "$IC_NODE" Node "$node_version"
$has_bun  && bl_seg "$IC_BUN" Bun "$bun_version"
$has_deno && bl_seg "$IC_DENO" Deno
$has_ts   && js_seg "$IC_TS" "TypeScript" "typescript"

# Slot 2: Package manager, then monorepo tools
[[ -n "$pkg_mgr" ]] && bl_seg "$IC_PKG" "$pkg_mgr"
$has_turbo && js_seg "$IC_PKG" "Turborepo" "turbo"
$has_nx    && js_seg "$IC_PKG" "Nx" "nx"

# ── React ecosystem ───────────────────────────────────────────────────────────
$has_next  && js_seg "$IC_NEXT"  "Next.js" "next"
( $has_react && ! $has_next && ! $has_remix && ! $has_react_router && ! $has_tanstack_start ) \
  && js_seg "$IC_REACT" "React" "react"
$has_remix && js_seg "$IC_REMIX" "Remix" "@remix-run/react"
$has_react_router && js_seg "$IC_REMIX" "React Router" "@react-router/dev"
$has_tanstack_start && js_seg "$IC_REACT" "TanStack Start" "$tanstack_start_pkg"

# ── Mobile ────────────────────────────────────────────────────────────────────
$has_expo && js_seg "$IC_EXPO" "Expo" "expo"
( $has_rn && ! $has_expo ) && js_seg "$IC_RN" "React Native" "react-native"

# ── Vue ecosystem ─────────────────────────────────────────────────────────────
$has_nuxt && js_seg "$IC_NUXT" "Nuxt" "nuxt"
( $has_vue && ! $has_nuxt ) && js_seg "$IC_VUE" "Vue" "vue"

# ── Svelte ecosystem ──────────────────────────────────────────────────────────
$has_sveltekit && js_seg "$IC_SVELTEKIT" "SvelteKit" "@sveltejs/kit"
( $has_svelte && ! $has_sveltekit ) && js_seg "$IC_SVELTE" "Svelte" "svelte"

# ── Other frameworks ──────────────────────────────────────────────────────────
$has_angular  && js_seg "$IC_ANGULAR"  "Angular"  "@angular/core"
$has_astro    && js_seg "$IC_ASTRO"    "Astro"    "astro"
$has_electron && js_seg "$IC_ELECTRON" "Electron" "electron"
$has_solid    && js_seg "$IC_SOLID"    "SolidJS"  "solid-js"
$has_preact   && js_seg "$IC_REACT"    "Preact"   "preact"
$has_qwik     && js_seg "$IC_WEB"      "Qwik"     "@builder.io/qwik"

# ── Server frameworks ─────────────────────────────────────────────────────────
$has_fastify  && js_seg "$IC_WEB"      "Fastify"  "fastify"
$has_nest     && js_seg "$IC_NEST"     "NestJS"   "@nestjs/core"
( $has_express && ! $has_nest ) && js_seg "$IC_WEB" "Express" "express"
$has_hono     && js_seg "$IC_WEB"      "Hono"     "hono"
$has_elysia   && js_seg "$IC_WEB"      "Elysia"   "elysia"
$has_koa      && js_seg "$IC_WEB"      "Koa"      "koa"

# Vite+ wraps Vite (its `vite` dep is an alias of @voidzero-dev/vite-plus-core).
$has_vite_plus && js_seg "$IC_VITE" "Vite+" "vite-plus"
# Vite — suppress when implied by Vite+ or a Vite-native meta-framework.
( $has_vite && ! $has_vite_plus && ! $has_nuxt && ! $has_sveltekit && ! $has_astro \
    && ! $has_react_router && ! $has_tanstack_start && ! $has_qwik ) \
  && js_seg "$IC_VITE" "Vite" "vite"

# ── Add-ons ──────────────────────────────────────────────────────────────────
$has_shadcn        && bl_seg "$IC_CSS" "shadcn/ui"
$has_tanstack_query && js_seg "$IC_WEB" "TanStack Query" "@tanstack/react-query"
$has_trpc          && js_seg "$IC_WEB" "tRPC" "@trpc/server"
$has_inertia       && js_seg "$IC_WEB" "Inertia" "@inertiajs/react"

# Slot 5: Testing
$has_jest            && js_seg "$IC_TEST" "Jest" "jest"
$has_vitest          && js_seg "$IC_TEST" "Vitest" "vitest"
$has_testing_library && bl_seg "$IC_TEST" "Testing Library"
$has_storybook       && bl_seg "$IC_TEST" "Storybook"
$has_playwright      && js_seg "$IC_TEST" "Playwright" "@playwright/test"
$has_cypress         && js_seg "$IC_TEST" "Cypress" "cypress"

# Slot 6: Tooling
# Sub-order: static analysis → ORM/DB → styling
$has_oxlint   && js_seg "$IC_LINT" "Oxlint"        "oxlint"
$has_eslint   && js_seg "$IC_LINT" "ESLint"        "eslint"
$has_oxfmt    && js_seg "$IC_FMT"  "Oxfmt"         "oxfmt"
$has_prettier && js_seg "$IC_FMT"  "Prettier"      "prettier"
$has_biome    && js_seg "$IC_LINT" "Biome"         "@biomejs/biome"
$has_prisma   && js_seg "$IC_DB"   "Prisma"        "prisma"
$has_drizzle  && js_seg "$IC_DB"   "Drizzle"       "drizzle-orm"
$has_typeorm  && js_seg "$IC_DB"   "TypeORM"       "typeorm"
$has_mongoose && js_seg "$IC_DB"   "Mongoose"      "mongoose"
$has_kysely   && js_seg "$IC_DB"   "Kysely"        "kysely"
$has_tailwind && js_seg "$IC_CSS"  "Tailwind CSS"  "tailwindcss"
$has_mui      && js_seg "$IC_CSS"  "MUI"           "@mui/material"
( $has_daisyui && $has_tailwind ) && bl_seg "$IC_CSS" "DaisyUI"
$has_unocss   && js_seg "$IC_CSS"  "UnoCSS"        "unocss"

bl_bar_finish "$_bar_gradient"
