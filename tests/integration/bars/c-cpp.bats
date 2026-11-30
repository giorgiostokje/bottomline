#!/usr/bin/env bats
# Integration tests for the c-cpp bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

# Minimal realistic CMakeLists.txt content used across multiple tests.
_write_cmake() {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
set(CMAKE_CXX_STANDARD 20)
find_package(GTest REQUIRED)
enable_testing()
CMAKE
}

@test "c-cpp: exits silently when no signal files present" {
  bar_run c-cpp "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "c-cpp: renders when CMakeLists.txt present" {
  _write_cmake
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"C++"* ]] || false
}

@test "c-cpp: renders when meson.build present" {
  printf 'project('"'"'myapp'"'"', '"'"'cpp'"'"')\n' > "$FAKE_PROJ/meson.build"
  bar_run c-cpp "$FAKE_PROJ"
  [[ -n "$BAR_OUTPUT" ]] || false
}

@test "c-cpp: renders when configure.ac present" {
  printf 'AC_INIT([myapp], [1.0])\n' > "$FAKE_PROJ/configure.ac"
  bar_run c-cpp "$FAKE_PROJ"
  [[ -n "$BAR_OUTPUT" ]] || false
}

@test "c-cpp: shows CMake in output when CMakeLists.txt present" {
  _write_cmake
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"CMake"* ]] || false
}

@test "c-cpp: shows Meson in output when meson.build present" {
  printf 'project('"'"'myapp'"'"', '"'"'cpp'"'"')\n' > "$FAKE_PROJ/meson.build"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Meson"* ]] || false
}

@test "c-cpp: shows Autotools in output when configure.ac present" {
  printf 'AC_INIT([myapp], [1.0])\n' > "$FAKE_PROJ/configure.ac"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Autotools"* ]] || false
}

@test "c-cpp: shows C++ standard when CMAKE_CXX_STANDARD is set" {
  _write_cmake
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"C++20"* ]] || false
}

@test "c-cpp: shows GoogleTest when detected in CMakeLists.txt" {
  _write_cmake
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"GoogleTest"* ]] || false
}

@test "c-cpp: shows Catch2 when detected in CMakeLists.txt" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
find_package(Catch2 REQUIRED)
enable_testing()
CMAKE
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Catch2"* ]] || false
}

@test "c-cpp: CTest shows when no other test framework found" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
enable_testing()
CMAKE
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"CTest"* ]] || false
}

@test "c-cpp: CTest does NOT show when GoogleTest is also present" {
  _write_cmake
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"CTest"* ]] || false
  [[ "$BAR_OUTPUT" == *"GoogleTest"* ]] || false
}

@test "c-cpp: shows clang-tidy when .clang-tidy file present" {
  _write_cmake
  touch "$FAKE_PROJ/.clang-tidy"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"clang-tidy"* ]] || false
}

@test "c-cpp: shows clang-format when .clang-format file present" {
  _write_cmake
  touch "$FAKE_PROJ/.clang-format"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"clang-format"* ]] || false
}

@test "c-cpp: shows cppcheck when referenced in CMakeLists.txt" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
find_program(CPPCHECK cppcheck)
CMAKE
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"cppcheck"* ]] || false
}

@test "c-cpp: shows vcpkg when vcpkg.json present" {
  _write_cmake
  printf '{"dependencies": []}\n' > "$FAKE_PROJ/vcpkg.json"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"vcpkg"* ]] || false
}

@test "c-cpp: shows Conan when conanfile.txt present" {
  _write_cmake
  printf '[requires]\n' > "$FAKE_PROJ/conanfile.txt"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Conan"* ]] || false
}

@test "c-cpp: shows Conan when conanfile.py present" {
  _write_cmake
  printf 'from conan.tools.cmake import CMake\n' > "$FAKE_PROJ/conanfile.py"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Conan"* ]] || false
}

@test "c-cpp: shows CMake version from cmake_minimum_required" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.28)
project(MyApp CXX)
CMAKE
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"3.28"* ]] || false
}

@test "c-cpp: detects C language from project() declaration" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp C)
CMAKE
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"C"* ]] || false
}

# ── Google Benchmark (slot 5) ────────────────────────────────────────────────

@test "c-cpp: shows Benchmark when detected in CMakeLists.txt" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
find_package(benchmark REQUIRED)
CMAKE
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Benchmark"* ]] || false
}

@test "c-cpp: shows Benchmark when detected in conanfile.txt" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
CMAKE
  printf '[requires]\nbenchmark/1.6.0\n' > "$FAKE_PROJ/conanfile.txt"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Benchmark"* ]] || false
}

@test "c-cpp: Benchmark coexists with GoogleTest" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
find_package(GTest REQUIRED)
find_package(benchmark REQUIRED)
CMAKE
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"GoogleTest"* ]] || false
  [[ "$BAR_OUTPUT" == *"Benchmark"* ]] || false
}

# ── nlohmann/json (slot 6) ───────────────────────────────────────────────────

@test "c-cpp: shows nlohmann/json when detected in CMakeLists.txt" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
find_package(nlohmann_json REQUIRED)
CMAKE
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"nlohmann/json"* ]] || false
}

@test "c-cpp: shows nlohmann/json when detected in conanfile.txt" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
CMAKE
  printf '[requires]\nnlohmann_json/3.10.0\n' > "$FAKE_PROJ/conanfile.txt"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"nlohmann/json"* ]] || false
}

@test "c-cpp: shows nlohmann/json when detected in vcpkg.json" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
CMAKE
  printf '{"dependencies": ["nlohmann-json"]}\n' > "$FAKE_PROJ/vcpkg.json"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"nlohmann/json"* ]] || false
}

# ── spdlog (slot 6) ──────────────────────────────────────────────────────────

@test "c-cpp: shows spdlog when detected in CMakeLists.txt" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
find_package(spdlog REQUIRED)
CMAKE
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"spdlog"* ]] || false
}

@test "c-cpp: shows spdlog when detected in conanfile.txt" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
CMAKE
  printf '[requires]\nspdlog/1.10.0\n' > "$FAKE_PROJ/conanfile.txt"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"spdlog"* ]] || false
}

@test "c-cpp: shows spdlog when detected in vcpkg.json" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
CMAKE
  printf '{"dependencies": ["spdlog"]}\n' > "$FAKE_PROJ/vcpkg.json"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"spdlog"* ]] || false
}

# ── Bazel / xmake (slot 2) ───────────────────────────────────────────────────

@test "c-cpp: renders Bazel for a Bazel-only C/C++ project (rules_cc)" {
  printf 'module(name = "app")\nbazel_dep(name = "rules_cc", version = "0.0.9")\n' > "$FAKE_PROJ/MODULE.bazel"
  printf '7.1.0\n' > "$FAKE_PROJ/.bazelversion"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"C/C++"* ]] || false
  [[ "$BAR_OUTPUT" == *"Bazel 7.1.0"* ]] || false
}

@test "c-cpp: renders Bazel when WORKSPACE has C/C++ sources but no rules_cc" {
  touch "$FAKE_PROJ/WORKSPACE"
  mkdir -p "$FAKE_PROJ/src"
  printf 'int main() { return 0; }\n' > "$FAKE_PROJ/src/main.cc"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Bazel"* ]] || false
}

@test "c-cpp: a Bazel workspace with no C/C++ adds no Bazel segment" {
  printf 'module(name = "app")\nbazel_dep(name = "rules_go", version = "0.46.0")\n' > "$FAKE_PROJ/MODULE.bazel"
  printf 'target("app")\n' > "$FAKE_PROJ/xmake.lua"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"xmake"* ]] || false
  [[ "$BAR_OUTPUT" != *"Bazel"* ]] || false
}

@test "c-cpp: shows Bazel beside CMake in a dual-build project" {
  _write_cmake
  printf 'cc_library(name = "lib", srcs = ["lib.cc"])\n' > "$FAKE_PROJ/BUILD.bazel"
  touch "$FAKE_PROJ/WORKSPACE.bazel"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"CMake"*"Bazel"* ]] || false
}

@test "c-cpp: renders xmake with version for an xmake-only project" {
  printf 'set_xmakever("2.8.5")\ntarget("app")\n  set_kind("binary")\n' > "$FAKE_PROJ/xmake.lua"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"C/C++"* ]] || false
  [[ "$BAR_OUTPUT" == *"xmake 2.8.5"* ]] || false
}

# ── Qt (slot 3) ──────────────────────────────────────────────────────────────

@test "c-cpp: shows Qt with major version from find_package(Qt6)" {
  cat > "$FAKE_PROJ/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.20)
project(MyApp CXX)
find_package(Qt6 REQUIRED COMPONENTS Widgets)
find_package(GTest REQUIRED)
CMAKE
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Qt v6"* ]] || false
  # Slot 3 (framework) sits after slot 2 (build) and before slot 5 (testing)
  [[ "$BAR_OUTPUT" == *"CMake"*"Qt"*"GoogleTest"* ]] || false
}

@test "c-cpp: shows Qt with version from conanfile.txt" {
  _write_cmake
  printf '[requires]\nqt/6.5.3\n' > "$FAKE_PROJ/conanfile.txt"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Qt v6.5.3"* ]] || false
}

@test "c-cpp: shows Qt when vcpkg.json depends on qtbase" {
  _write_cmake
  printf '{"dependencies": ["qtbase"]}\n' > "$FAKE_PROJ/vcpkg.json"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Qt"* ]] || false
}

@test "c-cpp: shows Qt when a qmake .pro file is present" {
  _write_cmake
  printf 'QT += widgets\n' > "$FAKE_PROJ/app.pro"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Qt"* ]] || false
}

@test "c-cpp: no Qt for a CMake + Bazel project without Qt" {
  _write_cmake
  printf 'cc_binary(name = "app", srcs = ["main.cc"])\n' > "$FAKE_PROJ/BUILD"
  touch "$FAKE_PROJ/MODULE.bazel"
  bar_run c-cpp "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Bazel"* ]] || false
  [[ "$BAR_OUTPUT" != *"Qt"* ]] || false
}

# ── Fix round 4 ───────────────────────────────────────────────────────────────

@test "c-cpp: a JS Bazel repo with C files only in node_modules does not render" {
  touch "$FAKE_PROJ/MODULE.bazel"
  printf 'js_library(name = "a")\n' > "$FAKE_PROJ/BUILD.bazel"
  mkdir -p "$FAKE_PROJ/node_modules/pkg" "$FAKE_PROJ/vendor/lib" "$FAKE_PROJ/third_party/z" "$FAKE_PROJ/bazel-out/k8"
  touch "$FAKE_PROJ/node_modules/pkg/x.c" "$FAKE_PROJ/vendor/lib/y.cc" \
        "$FAKE_PROJ/third_party/z/z.cpp" "$FAKE_PROJ/bazel-out/k8/o.c"
  bar_run c-cpp "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "c-cpp: renders .clang-format from the project root (SIGNAL_DIR subdirectory)" {
  mkdir -p "$FAKE_PROJ/native"
  printf 'cmake_minimum_required(VERSION 3.20)\nproject(app CXX)\n' > "$FAKE_PROJ/native/CMakeLists.txt"
  printf 'BasedOnStyle: LLVM\n' > "$FAKE_PROJ/.clang-format"
  printf 'Checks: "*"\n' > "$FAKE_PROJ/.clang-tidy"
  bar_run c-cpp "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/native"
  [[ "$BAR_OUTPUT" == *"clang-format"* ]] || false
  [[ "$BAR_OUTPUT" == *"clang-tidy"* ]] || false
}
