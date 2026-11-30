#!/usr/bin/env bash
# Bottomline bar: .NET ecosystem bar
# Renders for projects with *.csproj, *.fsproj, *.sln, global.json, or Directory.Build.props.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0
SIGNAL_DIR="${BOTTOMLINE_SIGNAL_DIR:-$PROJ}"

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

shopt -s nullglob
_csproj=("$SIGNAL_DIR"/*.csproj)
_fsproj=("$SIGNAL_DIR"/*.fsproj)
_sln=("$SIGNAL_DIR"/*.sln)
shopt -u nullglob

# Cache fingerprint: the fixed signal files plus the (at most two) project files
# this bar reads — the first .csproj and the first .fsproj.
bl_bar_init dotnet "#e8d9f5" "#512BD4" '["#1a0640","#2d0e6e"]' "$SIGNAL_DIR/global.json" "$SIGNAL_DIR/Directory.Build.props" "$SIGNAL_DIR/Directory.Build.targets" \
  "${_csproj[0]:-}" "${_fsproj[0]:-}"
[[ ${#_csproj[@]} -eq 0 && ${#_fsproj[@]} -eq 0 && ${#_sln[@]} -eq 0 \
  && ! -f "$SIGNAL_DIR/global.json" \
  && ! -f "$SIGNAL_DIR/Directory.Build.props" \
  && ! -f "$SIGNAL_DIR/Directory.Build.targets" ]] && exit 0

# Extracts PackageReference version from .csproj by partial package name match.
_csproj_pkg_version() {
  local pkg="$1" csproj="$2"
  grep -i "$pkg" "$csproj" 2>/dev/null \
    | grep -oiE 'Version="[^"]*"' \
    | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+(-[^"]+)?)?' | head -1
}

# ── Icons ─────────────────────────────────────────────────────────────────────
bl_icon_set IC_DOTNET  $'\xee\x9d\xbf' '🔷'  # U+E77F  nf-dev-dotnet
bl_icon_set IC_WEB     $'\xef\x83\xac' '🌐'  # U+F0EC  nf-fa-exchange
bl_icon_set IC_TEST    $'\xef\x81\x80' '🧪'  # U+F040  nf-fa-pencil
bl_icon_set IC_DB      $'\xef\x87\x80' '🗄'  # U+F1C0  nf-fa-database
bl_icon_set IC_LINT    $'\xef\x80\x8c' '✓'   # U+F00C  nf-fa-check
bl_icon_set IC_PROTO   $'\xef\x80\xa2' '📡'  # U+F022  nf-fa-signal
bl_icon_set IC_VALID   $'\xef\x80\x8c' '✓'   # U+F00C  nf-fa-check
bl_icon_set IC_PATTERN $'\xef\x83\xa2' '⟳'   # U+F0E2  nf-fa-refresh
bl_icon_set IC_LOG     $'\xef\x81\xab' '📋'  # U+F06B  nf-fa-tag
bl_icon_set IC_UI      $'\xef\x84\x88' '🖥'   # U+F108  nf-fa-desktop
bl_icon_set IC_CLOUD   $'\xef\x83\x82' '☁'   # U+F0C2  nf-fa-cloud

# ── SDK version ───────────────────────────────────────────────────────────────
sdk_version=''
if [[ -f "$SIGNAL_DIR/global.json" ]]; then
  sdk_version=$(jq -r '.sdk.version // empty' "$SIGNAL_DIR/global.json" 2>/dev/null)
fi
if [[ -z "$sdk_version" ]] && command -v dotnet &>/dev/null; then
  _dotnet_raw=$(dotnet --version 2>/dev/null)
  _dotnet_exit=$?
  (( _dotnet_exit != 0 )) && bl_log debug dotnet "dotnet --version exit=${_dotnet_exit}"
  sdk_version=$(printf '%s' "$_dotnet_raw" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
fi

# ── Project file: first .csproj, else first .fsproj ───────────────────────────
csproj=''
if [[ ${#_csproj[@]} -gt 0 ]]; then
  csproj="${_csproj[0]}"
elif [[ ${#_fsproj[@]} -gt 0 ]]; then
  csproj="${_fsproj[0]}"
fi

# Extracts <LangVersion> from a project file (e.g. 12, latest, preview).
_proj_lang_version() {
  grep -m1 '<LangVersion>' "$1" 2>/dev/null \
    | sed 's/.*<LangVersion>\(.*\)<\/LangVersion>.*/\1/' | tr -d '[:space:]'
}

# ── Language: .csproj → C#, .fsproj → F# ──────────────────────────────────────
cs_lang_version='' fs_lang_version=''
[[ ${#_csproj[@]} -gt 0 ]] && cs_lang_version=$(_proj_lang_version "${_csproj[0]}")
[[ ${#_fsproj[@]} -gt 0 ]] && fs_lang_version=$(_proj_lang_version "${_fsproj[0]}")

# ── Target framework from the project file ────────────────────────────────────
target_framework=''
if [[ -n "$csproj" ]]; then
  target_framework=$(grep -m1 '<TargetFramework>' "$csproj" 2>/dev/null \
    | sed 's/.*<TargetFramework>\(.*\)<\/TargetFramework>.*/\1/' | tr -d '[:space:]')
fi

# ── Detect ecosystem from the project file ────────────────────────────────────
framework=''
has_xunit=false
has_nunit=false
has_mstest=false
has_grpc=false
has_signalr=false
has_ef=false
has_dapper=false
has_stylecop=false
has_sonar=false
has_fv=false
has_mediatr=false
has_serilog=false
has_avalonia=false
has_wpf=false
has_winforms=false
has_aspire=false
has_orleans=false
has_fluentassertions=false
has_moq=false
has_nsubstitute=false
has_bunit=false
has_testcontainers=false

if [[ -n "$csproj" ]]; then
  grep -q 'Microsoft.AspNetCore.Components' "$csproj" 2>/dev/null && framework='Blazor'
  [[ -z "$framework" ]] && grep -q 'Microsoft.AspNetCore' "$csproj" 2>/dev/null && framework='ASP.NET Core'
  [[ -z "$framework" ]] && grep -q 'Microsoft.Maui' "$csproj" 2>/dev/null && framework='MAUI'

  grep -q '"xunit"' "$csproj" 2>/dev/null     && has_xunit=true
  grep -q '"NUnit"' "$csproj" 2>/dev/null     && has_nunit=true
  grep -q '"MSTest' "$csproj" 2>/dev/null     && has_mstest=true
  grep -q 'Grpc.AspNetCore' "$csproj" 2>/dev/null              && has_grpc=true
  grep -qE 'Microsoft\.AspNetCore\.SignalR(\.Client)?' "$csproj" 2>/dev/null && has_signalr=true
  grep -q 'Microsoft.EntityFrameworkCore' "$csproj" 2>/dev/null && has_ef=true
  grep -q '"Dapper"' "$csproj" 2>/dev/null                     && has_dapper=true
  grep -q 'StyleCop.Analyzers' "$csproj" 2>/dev/null            && has_stylecop=true
  grep -q 'SonarAnalyzer.CSharp' "$csproj" 2>/dev/null          && has_sonar=true
  grep -qE '"FluentValidation(\.AspNetCore)?"' "$csproj" 2>/dev/null && has_fv=true
  grep -q '"MediatR"' "$csproj" 2>/dev/null                     && has_mediatr=true
  grep -q '"Serilog"' "$csproj" 2>/dev/null                     && has_serilog=true

  grep -qE '"Avalonia(\.[A-Za-z.]+)?"' "$csproj" 2>/dev/null            && has_avalonia=true
  grep -qiE '<UseWPF>[[:space:]]*true' "$csproj" 2>/dev/null           && has_wpf=true
  grep -qiE '<UseWindowsForms>[[:space:]]*true' "$csproj" 2>/dev/null  && has_winforms=true
  grep -qE 'Aspire\.Hosting|Aspire\.AppHost\.Sdk|<IsAspireHost>[[:space:]]*true' "$csproj" 2>/dev/null && has_aspire=true
  grep -q 'Microsoft.Orleans' "$csproj" 2>/dev/null                     && has_orleans=true

  grep -q '"FluentAssertions"' "$csproj" 2>/dev/null  && has_fluentassertions=true
  grep -q '"Moq"' "$csproj" 2>/dev/null               && has_moq=true
  grep -q '"NSubstitute"' "$csproj" 2>/dev/null       && has_nsubstitute=true
  grep -qi '"bunit"' "$csproj" 2>/dev/null            && has_bunit=true
  grep -q '"Testcontainers' "$csproj" 2>/dev/null     && has_testcontainers=true
fi

# Extract versions for EF Core, StyleCop, SonarAnalyzer
ef_version='' stylecop_version='' sonar_version=''
avalonia_version='' aspire_version='' orleans_version=''
if [[ -n "$csproj" ]]; then
  $has_avalonia && avalonia_version=$(_csproj_pkg_version '"Avalonia"' "$csproj")
  $has_aspire   && aspire_version=$(_csproj_pkg_version "Aspire" "$csproj")
  $has_orleans  && orleans_version=$(_csproj_pkg_version "Microsoft.Orleans" "$csproj")
  $has_ef       && ef_version=$(_csproj_pkg_version "EntityFrameworkCore" "$csproj")
  $has_stylecop && stylecop_version=$(_csproj_pkg_version "StyleCop" "$csproj")
  $has_sonar    && sonar_version=$(_csproj_pkg_version "SonarAnalyzer" "$csproj")
fi

# ── Segments ──────────────────────────────────────────────────────────────────
bl_version_seg "$IC_DOTNET" .NET "$sdk_version"

[[ -n "$target_framework" ]] && bl_seg "" "$target_framework"

# Slot 1: Language (C# / F#, with LangVersion when the project file sets it)
[[ ${#_csproj[@]} -gt 0 ]] && bl_data_seg "" "C#" "$cs_lang_version"
[[ ${#_fsproj[@]} -gt 0 ]] && bl_data_seg "" "F#" "$fs_lang_version"

# Slot 3: Framework
[[ -n "$framework" ]] && bl_seg "$IC_WEB" "$framework"
$has_avalonia && bl_version_seg "$IC_UI" Avalonia "$avalonia_version"
$has_wpf      && bl_seg "$IC_UI" WPF
$has_winforms && bl_seg "$IC_UI" WinForms
$has_aspire   && bl_version_seg "$IC_CLOUD" ".NET Aspire" "$aspire_version"
$has_orleans  && bl_version_seg "$IC_CLOUD" Orleans "$orleans_version"

# Slot 4: Add-ons
$has_grpc    && bl_seg "$IC_PROTO" gRPC
$has_signalr && bl_seg "$IC_WEB" SignalR

# Slot 5: Testing
$has_xunit  && bl_seg "$IC_TEST" xUnit
$has_nunit  && bl_seg "$IC_TEST" NUnit
$has_mstest && bl_seg "$IC_TEST" MSTest
$has_bunit            && bl_seg "$IC_TEST" bUnit
$has_fluentassertions && bl_seg "$IC_TEST" FluentAssertions
$has_moq              && bl_seg "$IC_TEST" Moq
$has_nsubstitute      && bl_seg "$IC_TEST" NSubstitute
$has_testcontainers   && bl_seg "$IC_TEST" Testcontainers

# Slot 6: Tooling
$has_stylecop && bl_version_seg "$IC_LINT" StyleCop "$stylecop_version"
$has_sonar    && bl_version_seg "$IC_LINT" SonarAnalyzer "$sonar_version"
$has_fv       && bl_seg "$IC_VALID" FluentValidation
$has_mediatr  && bl_seg "$IC_PATTERN" MediatR
$has_ef       && bl_version_seg "$IC_DB" "EF Core" "$ef_version"
$has_dapper   && bl_seg "$IC_DB" Dapper
$has_serilog  && bl_seg "$IC_LOG" Serilog

bl_bar_finish "$_bar_gradient"
