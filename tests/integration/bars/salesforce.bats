#!/usr/bin/env bats
# Integration tests for the salesforce bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

_minimal_sfdx_json() {
  cat > "$FAKE_PROJ/sfdx-project.json" <<'EOF'
{
  "packageDirectories": [{ "path": "force-app", "default": true }],
  "sfdcLoginUrl": "https://login.salesforce.com",
  "sourceApiVersion": "59.0"
}
EOF
}

@test "salesforce: exits silently when no sfdx-project.json" {
  bar_run salesforce "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "salesforce: renders Salesforce label" {
  _minimal_sfdx_json
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Salesforce"* ]] || false
}

@test "salesforce: shows source API version" {
  _minimal_sfdx_json
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"API"* ]] || false
  [[ "$BAR_OUTPUT" == *"59.0"* ]] || false
}

@test "salesforce: shows target org from project .sf/config.json" {
  _minimal_sfdx_json
  mkdir -p "$FAKE_PROJ/.sf"
  printf '{"target-org":"my-dev-org"}\n' > "$FAKE_PROJ/.sf/config.json"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"my-dev-org"* ]] || false
}

@test "salesforce: shows target org from legacy .sfdx/sfdx-config.json" {
  _minimal_sfdx_json
  mkdir -p "$FAKE_PROJ/.sfdx"
  printf '{"defaultusername":"legacy-org"}\n' > "$FAKE_PROJ/.sfdx/sfdx-config.json"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"legacy-org"* ]] || false
}

@test "salesforce: .sf/config.json takes priority over .sfdx/sfdx-config.json" {
  _minimal_sfdx_json
  mkdir -p "$FAKE_PROJ/.sf"
  printf '{"target-org":"sf-org"}\n' > "$FAKE_PROJ/.sf/config.json"
  mkdir -p "$FAKE_PROJ/.sfdx"
  printf '{"defaultusername":"legacy-org"}\n' > "$FAKE_PROJ/.sfdx/sfdx-config.json"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"sf-org"* ]] || false
  [[ "$BAR_OUTPUT" != *"legacy-org"* ]] || false
}

@test "salesforce: shows sandbox indicator for test.salesforce.com" {
  cat > "$FAKE_PROJ/sfdx-project.json" <<'EOF'
{
  "packageDirectories": [{ "path": "force-app", "default": true }],
  "sfdcLoginUrl": "https://test.salesforce.com",
  "sourceApiVersion": "59.0"
}
EOF
  mkdir -p "$FAKE_PROJ/.sf"
  printf '{"target-org":"my-sandbox"}\n' > "$FAKE_PROJ/.sf/config.json"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"sandbox"* ]] || false
}

@test "salesforce: no sandbox indicator for production login URL" {
  _minimal_sfdx_json
  mkdir -p "$FAKE_PROJ/.sf"
  printf '{"target-org":"my-prod-org"}\n' > "$FAKE_PROJ/.sf/config.json"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"sandbox"* ]] || false
}

@test "salesforce: shows sandbox indicator from auth file when sfdcLoginUrl is production" {
  _minimal_sfdx_json  # sets sfdcLoginUrl = https://login.salesforce.com
  local fake_home; fake_home=$(mktemp -d)
  mkdir -p "$fake_home/.sf" "$fake_home/.sfdx"
  printf '{"target-org":"logik"}\n'                                  > "$fake_home/.sf/config.json"
  printf '{"orgs":{"logik":"user@example.com.logik"}}\n'            > "$fake_home/.sfdx/alias.json"
  printf '{"username":"user@example.com.logik","isSandbox":true}\n' \
    > "$fake_home/.sfdx/user@example.com.logik.json"
  BAR_OUTPUT_RAW=$(
    HOME="$fake_home" BOTTOMLINE_PROJECT_DIR="$FAKE_PROJ" BOTTOMLINE_LIB="$BOTTOMLINE_ROOT/lib" \
    BOTTOMLINE_ICON_TYPE=none BOTTOMLINE_GRADIENT='"#1a1a1a"' BOTTOMLINE_BAR_COLORS= \
    BOTTOMLINE_BG_R=26 BOTTOMLINE_BG_G=26 BOTTOMLINE_BG_B=26 BOTTOMLINE_SEP='|' \
    BOTTOMLINE_BOLD='' BOTTOMLINE_RESET='' BOTTOMLINE_TEXT_HEX='#e2d5c3' \
    BOTTOMLINE_ACCENT_HEX='#da7756' BOTTOMLINE_WARN_HEX='#f4a261' \
    BOTTOMLINE_DANGER_HEX='#e05a4e' \
    bash "$BOTTOMLINE_ROOT/bars/salesforce.sh"
  )
  BAR_OUTPUT=$(printf '%s' "$BAR_OUTPUT_RAW" | strip_ansi)
  rm -rf "$fake_home"
  [[ "$BAR_OUTPUT" == *"sandbox"* ]] || false
}

@test "salesforce: no org segment when no config files present" {
  _minimal_sfdx_json
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Salesforce"* ]] || false
  [[ "$BAR_OUTPUT" != *"my-dev-org"* ]] || false
}

@test "salesforce: shows namespace when set in project config" {
  cat > "$FAKE_PROJ/sfdx-project.json" <<'EOF'
{
  "packageDirectories": [{ "path": "force-app", "default": true }],
  "namespace": "myns",
  "sfdcLoginUrl": "https://login.salesforce.com",
  "sourceApiVersion": "59.0"
}
EOF
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"myns"* ]] || false
}

@test "salesforce: omits namespace when not set" {
  _minimal_sfdx_json
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"ns:"* ]] || false
}

@test "salesforce: resolves alias to username via legacy ~/.sfdx/alias.json" {
  _minimal_sfdx_json
  local fake_home
  fake_home=$(mktemp -d)
  mkdir -p "$fake_home/.sf" "$fake_home/.sfdx"
  printf '{"target-org":"staging"}\n'                          > "$fake_home/.sf/config.json"
  printf '{"orgs":{"staging":"user@example.com.staging"}}\n'  > "$fake_home/.sfdx/alias.json"
  BAR_OUTPUT_RAW=$(
    HOME="$fake_home" \
    BOTTOMLINE_PROJECT_DIR="$FAKE_PROJ" \
    BOTTOMLINE_LIB="$BOTTOMLINE_ROOT/lib" \
    BOTTOMLINE_ICON_TYPE=none \
    BOTTOMLINE_GRADIENT='"#1a1a1a"' \
    BOTTOMLINE_BAR_COLORS= \
    BOTTOMLINE_BG_R=26 BOTTOMLINE_BG_G=26 BOTTOMLINE_BG_B=26 \
    BOTTOMLINE_SEP='|' \
    BOTTOMLINE_BOLD='' BOTTOMLINE_RESET='' \
    BOTTOMLINE_TEXT_HEX='#e2d5c3' \
    BOTTOMLINE_ACCENT_HEX='#da7756' \
    BOTTOMLINE_WARN_HEX='#f4a261' \
    BOTTOMLINE_DANGER_HEX='#e05a4e' \
    bash "$BOTTOMLINE_ROOT/bars/salesforce.sh"
  )
  BAR_OUTPUT=$(printf '%s' "$BAR_OUTPUT_RAW" | strip_ansi)
  rm -rf "$fake_home"
  [[ "$BAR_OUTPUT" == *"user@example.com.staging"* ]] || false
}

@test "salesforce: shows username directly when target-org is an email" {
  _minimal_sfdx_json
  mkdir -p "$FAKE_PROJ/.sf"
  printf '{"target-org":"dev@example.com"}\n' > "$FAKE_PROJ/.sf/config.json"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"dev@example.com"* ]] || false
}

@test "salesforce: PMD detected from .pmdrc config file" {
  _minimal_sfdx_json
  touch "$FAKE_PROJ/.pmdrc"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PMD"* ]] || false
}

@test "salesforce: code-analyzer.yml shows Code Analyzer, not PMD (Code Analyzer wraps PMD)" {
  _minimal_sfdx_json
  touch "$FAKE_PROJ/code-analyzer.yml"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Code Analyzer"* ]] || false
  [[ "$BAR_OUTPUT" != *"PMD"* ]] || false
}

@test "salesforce: Code Analyzer suppresses PMD from .pmdrc" {
  _minimal_sfdx_json
  touch "$FAKE_PROJ/.pmdrc" "$FAKE_PROJ/code-analyzer.yml"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Code Analyzer"* ]] || false
  [[ "$BAR_OUTPUT" != *"PMD"* ]] || false
}

@test "salesforce: ESLint LWC detected from package.json" {
  _minimal_sfdx_json
  cat > "$FAKE_PROJ/package.json" <<'EOF'
{
  "devDependencies": {
    "@salesforce/eslint-config-lwc": "^3.0.0"
  }
}
EOF
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ESLint"* ]] || false
  [[ "$BAR_OUTPUT" == *"LWC"* ]] || false
}

@test "salesforce: neither PMD nor ESLint when absent" {
  _minimal_sfdx_json
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"PMD"* ]] || false
  [[ "$BAR_OUTPUT" != *"ESLint"* ]] || false
}

@test "salesforce: sanitises target_org path separators before legacy ~/.sfdx lookup" {
  _minimal_sfdx_json
  mkdir -p "$FAKE_PROJ/.sf"
  printf '{"target-org":"path/alias"}\n' > "$FAKE_PROJ/.sf/config.json"

  local fake_home; fake_home=$(mktemp -d)
  mkdir -p "$fake_home/.sfdx"
  printf '{"username":"safe@org.example"}\n' > "$fake_home/.sfdx/alias.json"

  local saved_home="$HOME"
  HOME="$fake_home"
  bar_run salesforce "$FAKE_PROJ"
  HOME="$saved_home"
  rm -rf "$fake_home"

  [[ "$BAR_OUTPUT" == *"safe@org.example"* ]] || false
}

# ── LWC Jest (slot 5), Code Analyzer and Prettier Apex (slot 6) ───────────────

_sf_package_json() {
  jq -n --args '{devDependencies: ($ARGS.positional | map({(.): "*"}) | add)}' "$@" \
    > "$FAKE_PROJ/package.json"
}

@test "salesforce: LWC Jest detected from package.json" {
  _minimal_sfdx_json
  _sf_package_json @salesforce/sfdx-lwc-jest
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Jest (LWC)"* ]] || false
}

@test "salesforce: no LWC Jest without the dependency" {
  _minimal_sfdx_json
  _sf_package_json @salesforce/eslint-config-lwc
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Jest"* ]] || false
}

@test "salesforce: Prettier Apex detected from package.json" {
  _minimal_sfdx_json
  _sf_package_json prettier-plugin-apex
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Prettier Apex"* ]] || false
}

@test "salesforce: Code Analyzer detected from code-analyzer.yml" {
  _minimal_sfdx_json
  touch "$FAKE_PROJ/code-analyzer.yml"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Code Analyzer"* ]] || false
}

@test "salesforce: Code Analyzer detected from code-analyzer.yaml" {
  _minimal_sfdx_json
  touch "$FAKE_PROJ/code-analyzer.yaml"
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Code Analyzer"* ]] || false
}

@test "salesforce: Code Analyzer detected from @salesforce/plugin-code-analyzer" {
  _minimal_sfdx_json
  _sf_package_json @salesforce/plugin-code-analyzer
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Code Analyzer"* ]] || false
}

@test "salesforce: Code Analyzer detected from @salesforce/sfdx-scanner" {
  _minimal_sfdx_json
  _sf_package_json @salesforce/sfdx-scanner
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Code Analyzer"* ]] || false
}

@test "salesforce: no Code Analyzer or Prettier Apex when absent" {
  _minimal_sfdx_json
  _sf_package_json @salesforce/sfdx-lwc-jest
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Code Analyzer"* ]] || false
  [[ "$BAR_OUTPUT" != *"Prettier"* ]] || false
}

@test "salesforce: testing renders before tooling, analyzers before formatters" {
  _minimal_sfdx_json
  touch "$FAKE_PROJ/.pmdrc"
  _sf_package_json @salesforce/sfdx-lwc-jest @salesforce/eslint-config-lwc \
    prettier-plugin-apex @salesforce/plugin-code-analyzer
  bar_run salesforce "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"API"*"Jest (LWC)"*"Code Analyzer"*"ESLint (LWC)"*"Prettier Apex"* ]] || false
  [[ "$BAR_OUTPUT" != *"PMD"* ]] || false
}

# ── BOTTOMLINE_SIGNAL_DIR: config file beside a manifest in a subdirectory ───

@test "salesforce: Code Analyzer detected from code-analyzer.yml in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/sf"
  printf '{"packageDirectories":[{"path":"force-app","default":true}],"sourceApiVersion":"60.0"}\n' > "$FAKE_PROJ/sf/sfdx-project.json"
  touch "$FAKE_PROJ/sf/code-analyzer.yml"
  bar_run salesforce "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/sf"
  [[ "$BAR_OUTPUT" == *"Code Analyzer"* ]] || false
}
