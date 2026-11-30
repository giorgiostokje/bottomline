#!/usr/bin/env bash
# Bottomline bar: C/C++ ecosystem bar
# Renders for projects with CMakeLists.txt, meson.build, configure.ac, xmake.lua,
# or a Bazel workspace (MODULE.bazel / WORKSPACE / WORKSPACE.bazel) with C/C++ in it.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0
SIGNAL_DIR="${BOTTOMLINE_SIGNAL_DIR:-$PROJ}"

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

bl_bar_init c-cpp "#dce8f0" "#4a8db7" '["#0a1520","#0f2535"]' \
  "$SIGNAL_DIR/CMakeLists.txt" "$SIGNAL_DIR/meson.build" "$SIGNAL_DIR/configure.ac" \
  "$SIGNAL_DIR/conanfile.txt" "$SIGNAL_DIR/conanfile.py" "$SIGNAL_DIR/vcpkg.json" \
  "$SIGNAL_DIR/MODULE.bazel" "$SIGNAL_DIR/WORKSPACE" "$SIGNAL_DIR/WORKSPACE.bazel" \
  "$SIGNAL_DIR/BUILD" "$SIGNAL_DIR/BUILD.bazel" "$SIGNAL_DIR/.bazelversion" "$SIGNAL_DIR/xmake.lua"

# Hard guard: exit silently if not a C/C++ project
has_cmake=false has_meson=false has_autotools=false
[[ -f "$SIGNAL_DIR/CMakeLists.txt" ]] && has_cmake=true
[[ -f "$SIGNAL_DIR/meson.build" ]]    && has_meson=true
[[ -f "$SIGNAL_DIR/configure.ac" ]]   && has_autotools=true

# xmake is a C/C++-first build system: xmake.lua alone is enough.
has_xmake=false
[[ -f "$SIGNAL_DIR/xmake.lua" ]] && has_xmake=true

# Bazel builds many languages, so a Bazel workspace counts only when it shows C/C++:
# rules_cc / cc_* rules in the root Bazel files, or C/C++ sources near the root.
has_bazel=false
bazel_files=()
for _f in MODULE.bazel WORKSPACE WORKSPACE.bazel; do
  [[ -f "$SIGNAL_DIR/$_f" ]] && bazel_files+=("$SIGNAL_DIR/$_f")
done
if (( ${#bazel_files[@]} > 0 )); then
  for _f in BUILD BUILD.bazel; do
    [[ -f "$SIGNAL_DIR/$_f" ]] && bazel_files+=("$SIGNAL_DIR/$_f")
  done
  if grep -qE 'rules_cc|cc_(library|binary|test)' "${bazel_files[@]}" 2>/dev/null; then
    has_bazel=true
  elif find "$SIGNAL_DIR" -mindepth 1 -maxdepth 3 \
         \( -name node_modules -o -name vendor -o -name third_party -o -name .git -o -name 'bazel-*' \) -prune \
         -o -type f \( -name '*.cc' -o -name '*.cpp' -o -name '*.cxx' -o -name '*.c' \) -print 2>/dev/null \
         | grep -q .; then
    has_bazel=true
  fi
fi

$has_cmake || $has_meson || $has_autotools || $has_bazel || $has_xmake || exit 0

bl_icon_set IC_CPLUSPLUS $'\xee\x98\xa3' '⚙'
bl_icon_set IC_BUILD     $'\xef\x80\x93' '🔨'
bl_icon_set IC_TEST      $'\xef\x81\x80' '🧪'
bl_icon_set IC_LINT      $'\xef\x80\x8c' '✓'
bl_icon_set IC_PKG       $'\xef\x80\xbc' '📦'
bl_icon_set IC_DATA      $'\xef\x87\x80' '{ }'
bl_icon_set IC_LOG       $'\xef\x81\xab' '📋'
bl_icon_set IC_GUI       $'\xef\x84\x88' '🖥'   # U+F108  nf-fa-desktop (GUI framework)


# ── Slot 1: Detect language (C, C++, or C/C++) ────────────────────────────────
lang='C/C++'
if $has_cmake; then
  cmake_content=$(cat "$SIGNAL_DIR/CMakeLists.txt" 2>/dev/null)
  has_cxx=false
  has_c=false
  # Check project() call for language tags
  if printf '%s' "$cmake_content" | grep -qiE 'project\([^)]*CXX'; then
    has_cxx=true
  fi
  if printf '%s' "$cmake_content" | grep -qiE 'project\([^)]*C[ )"]' && \
     ! printf '%s' "$cmake_content" | grep -qiE 'project\([^)]*CXX'; then
    has_c=true
  fi
  # Fallback: scan src/ for source file extensions
  if ! $has_cxx && ! $has_c; then
    if find "$SIGNAL_DIR/src" -maxdepth 3 \( -name "*.cpp" -o -name "*.cxx" -o -name "*.cc" \) 2>/dev/null | grep -q .; then
      has_cxx=true
    fi
    if find "$SIGNAL_DIR/src" -maxdepth 3 -name "*.c" 2>/dev/null | grep -q .; then
      has_c=true
    fi
  fi
  if $has_cxx && $has_c; then
    lang='C/C++'
  elif $has_cxx; then
    lang='C++'
  elif $has_c; then
    lang='C'
  fi
fi

# ── Standard version ──────────────────────────────────────────────────────────
lang_standard=''
if $has_cmake; then
  if [[ "$lang" == 'C++' || "$lang" == 'C/C++' ]]; then
    cpp_standard=$(grep -m1 'CMAKE_CXX_STANDARD' "$SIGNAL_DIR/CMakeLists.txt" 2>/dev/null \
      | grep -oE '[0-9]{2,3}' | head -1)
    [[ -n "$cpp_standard" ]] && lang_standard="C++${cpp_standard}"
  fi
  if [[ "$lang" == 'C' ]]; then
    c_standard=$(grep -m1 'CMAKE_C_STANDARD' "$SIGNAL_DIR/CMakeLists.txt" 2>/dev/null \
      | grep -oE '[0-9]{2,3}' | head -1)
    [[ -n "$c_standard" ]] && lang_standard="C${c_standard}"
  fi
fi

# ── Slot 2: Build system ──────────────────────────────────────────────────────
build_system=''
build_version=''
if $has_cmake; then
  build_system='CMake'
  cmake_version=$(grep -m1 -i 'cmake_minimum_required' "$SIGNAL_DIR/CMakeLists.txt" 2>/dev/null \
    | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1)
elif $has_meson; then
  build_system='Meson'
  meson_version=$(grep -m1 'meson_version' "$SIGNAL_DIR/meson.build" 2>/dev/null \
    | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1)
  build_version="$meson_version"
elif $has_autotools; then
  build_system='Autotools'
fi
# Promote cmake_version to build_version
if [[ "$build_system" == 'CMake' ]]; then
  build_version="${cmake_version:-}"
fi

# Bazel and xmake are shown beside the build system above: dual-build repos
# (CMake + Bazel) are common, and each is a separate build system.
bazel_version=''
if $has_bazel && [[ -f "$SIGNAL_DIR/.bazelversion" ]]; then
  bazel_version=$(grep -m1 -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' "$SIGNAL_DIR/.bazelversion" 2>/dev/null)
fi
xmake_version=''
if $has_xmake; then
  xmake_version=$(grep -m1 'set_xmakever' "$SIGNAL_DIR/xmake.lua" 2>/dev/null \
    | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1)
fi

# ── Slot 3: Framework (Qt) ────────────────────────────────────────────────────
has_qt=false
qt_version=''
if $has_cmake; then
  _qt_major=$(grep -m1 -oiE 'find_package\([[:space:]]*Qt[56]' "$SIGNAL_DIR/CMakeLists.txt" 2>/dev/null \
    | grep -oE '[56]$')
  [[ -n "$_qt_major" ]] && has_qt=true && qt_version="$_qt_major"
fi
if ! $has_qt; then
  for _f in conanfile.txt conanfile.py; do
    _qt_ref=$(grep -m1 -oE '(^|["[:space:]])qt/[0-9][0-9.]*' "$SIGNAL_DIR/$_f" 2>/dev/null)
    if [[ -n "$_qt_ref" ]]; then
      has_qt=true
      qt_version="${_qt_ref##*/}"
      break
    fi
  done
fi
if ! $has_qt && [[ -f "$SIGNAL_DIR/vcpkg.json" ]]; then
  grep -qE '"qt(base|5|5-base)?"' "$SIGNAL_DIR/vcpkg.json" 2>/dev/null && has_qt=true
fi
if ! $has_qt && $has_xmake; then
  grep -qE 'qt\.(widgetapp|quickapp|console|static|shared)|add_requires\([^)]*"qt' \
    "$SIGNAL_DIR/xmake.lua" 2>/dev/null && has_qt=true
fi
if ! $has_qt; then
  for _f in "$SIGNAL_DIR"/*.pro; do
    [[ -f "$_f" ]] && has_qt=true && break
  done
fi

# ── Slot 4: Package managers (add-ons) ───────────────────────────────────────
has_conan=false
has_vcpkg=false
[[ -f "$SIGNAL_DIR/conanfile.txt" || -f "$SIGNAL_DIR/conanfile.py" ]] && has_conan=true
[[ -f "$SIGNAL_DIR/vcpkg.json" ]]                                && has_vcpkg=true

# ── Slot 5: Testing ───────────────────────────────────────────────────────────
has_gtest=false has_catch2=false has_doctest=false has_boosttest=false has_ctest=false
cmake_for_test="$SIGNAL_DIR/CMakeLists.txt"
meson_for_test="$SIGNAL_DIR/meson.build"

if $has_cmake && [[ -f "$cmake_for_test" ]]; then
  grep -qiE 'gtest|googletest|google_test|GTest' "$cmake_for_test" 2>/dev/null && has_gtest=true
  grep -qiE 'Catch2|catch2'                       "$cmake_for_test" 2>/dev/null && has_catch2=true
  grep -qi  'doctest'                              "$cmake_for_test" 2>/dev/null && has_doctest=true
  grep -qi  'Boost.*unit_test\|boost_unit_test'    "$cmake_for_test" 2>/dev/null && has_boosttest=true
  # CTest is a fallback — show only when no higher-level framework found
  if ! $has_gtest && ! $has_catch2 && ! $has_doctest && ! $has_boosttest; then
    grep -qi 'enable_testing\|include(CTest)' "$cmake_for_test" 2>/dev/null && has_ctest=true
  fi
elif $has_meson && [[ -f "$meson_for_test" ]]; then
  grep -qiE 'gtest|googletest'    "$meson_for_test" 2>/dev/null && has_gtest=true
  grep -qiE 'Catch2|catch2'       "$meson_for_test" 2>/dev/null && has_catch2=true
  grep -qi  'doctest'             "$meson_for_test" 2>/dev/null && has_doctest=true
fi

has_benchmark=false
if $has_cmake && [[ -f "$SIGNAL_DIR/CMakeLists.txt" ]]; then
  grep -qiE 'benchmark' "$SIGNAL_DIR/CMakeLists.txt" 2>/dev/null && has_benchmark=true
fi
if ! $has_benchmark; then
  grep -qi 'benchmark' "$SIGNAL_DIR/conanfile.txt" 2>/dev/null && has_benchmark=true
  grep -qi 'benchmark' "$SIGNAL_DIR/conanfile.py" 2>/dev/null && has_benchmark=true
fi

# ── Slot 6: Tooling ───────────────────────────────────────────────────────────
has_clangtidy=false has_cppcheck=false has_clangformat=false
bl_config_file .clang-tidy && has_clangtidy=true
if ! $has_clangtidy && $has_cmake && [[ -f "$SIGNAL_DIR/CMakeLists.txt" ]]; then
  grep -qi 'find_program.*CLANG_TIDY\|clang.tidy' "$SIGNAL_DIR/CMakeLists.txt" 2>/dev/null && has_clangtidy=true
fi
if $has_cmake && [[ -f "$SIGNAL_DIR/CMakeLists.txt" ]]; then
  grep -qi 'cppcheck' "$SIGNAL_DIR/CMakeLists.txt" 2>/dev/null && has_cppcheck=true
fi
bl_config_file .cppcheck && has_cppcheck=true
bl_config_file .clang-format && has_clangformat=true

has_nlohmann_json=false
has_spdlog=false
if $has_cmake && [[ -f "$SIGNAL_DIR/CMakeLists.txt" ]]; then
  grep -qi 'nlohmann' "$SIGNAL_DIR/CMakeLists.txt" 2>/dev/null && has_nlohmann_json=true
  grep -qi 'spdlog'   "$SIGNAL_DIR/CMakeLists.txt" 2>/dev/null && has_spdlog=true
fi
if ! $has_nlohmann_json; then
  grep -qi 'nlohmann_json' "$SIGNAL_DIR/conanfile.txt" 2>/dev/null && has_nlohmann_json=true
  grep -qi 'nlohmann_json' "$SIGNAL_DIR/conanfile.py" 2>/dev/null && has_nlohmann_json=true
  grep -qi 'nlohmann-json' "$SIGNAL_DIR/vcpkg.json" 2>/dev/null && has_nlohmann_json=true
fi
if ! $has_spdlog; then
  grep -qi 'spdlog' "$SIGNAL_DIR/conanfile.txt" 2>/dev/null && has_spdlog=true
  grep -qi 'spdlog' "$SIGNAL_DIR/conanfile.py" 2>/dev/null && has_spdlog=true
  grep -qi 'spdlog' "$SIGNAL_DIR/vcpkg.json" 2>/dev/null && has_spdlog=true
fi

# ── Slot 1: Runtime ───────────────────────────────────────────────────────────
# Values read from project files go through bl_clean before a raw add_seg.
bl_clean_to lang_standard "$lang_standard"
bl_clean_to build_version "$build_version"
lang_seg="${FG_ACCENT}${IC_CPLUSPLUS} ${FG_TEXT}${lang}"
[[ -n "$lang_standard" ]] && lang_seg+=" ${N}${FG_ACCENT}${lang_standard}"
add_seg "$lang_seg"

# ── Slot 2: Build system ──────────────────────────────────────────────────────
if [[ -n "$build_system" ]]; then
  build_seg="${FG_ACCENT}${IC_BUILD} ${FG_TEXT}${build_system}"
  [[ -n "$build_version" ]] && build_seg+=" ${N}${FG_ACCENT}${build_version}"
  add_seg "$build_seg"
fi
$has_bazel && bl_data_seg "$IC_BUILD" Bazel "$bazel_version"
$has_xmake && bl_data_seg "$IC_BUILD" xmake "$xmake_version"

# ── Slot 3: Framework ─────────────────────────────────────────────────────────
$has_qt && bl_seg "$IC_GUI" Qt "$qt_version"

# ── Slot 4: Package managers ──────────────────────────────────────────────────
$has_conan && bl_seg "$IC_PKG" Conan
$has_vcpkg && bl_seg "$IC_PKG" vcpkg

# ── Slot 5: Testing ───────────────────────────────────────────────────────────
$has_gtest     && bl_seg "$IC_TEST" GoogleTest
$has_catch2    && bl_seg "$IC_TEST" Catch2
$has_doctest   && bl_seg "$IC_TEST" doctest
$has_boosttest && bl_seg "$IC_TEST" Boost.Test
$has_ctest     && bl_seg "$IC_TEST" CTest
$has_benchmark && bl_seg "$IC_TEST" Benchmark

# ── Slot 6: Tooling ───────────────────────────────────────────────────────────
# Static analysis first, then formatter
$has_clangtidy    && bl_seg "$IC_LINT" clang-tidy
$has_cppcheck     && bl_seg "$IC_LINT" cppcheck
$has_clangformat  && bl_seg "$IC_LINT" clang-format
$has_nlohmann_json && bl_seg "$IC_DATA" 'nlohmann/json'
$has_spdlog       && bl_seg "$IC_LOG" spdlog

bl_bar_finish "$_bar_gradient"
