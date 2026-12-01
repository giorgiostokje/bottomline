#!/usr/bin/env bats
# Integration tests for the dart bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "dart: exits silently when no pubspec.yaml" {
  bar_run dart "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "dart: renders Dart and package name from pubspec.yaml" {
  cat > "$FAKE_PROJ/pubspec.yaml" <<'EOF'
name: my_app
description: A sample app.
environment:
  sdk: '>=3.0.0 <4.0.0'
EOF
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Dart"* ]] || false
  [[ "$BAR_OUTPUT" == *"my_app"* ]] || false
}

@test "dart: renders SDK version from environment.sdk" {
  cat > "$FAKE_PROJ/pubspec.yaml" <<'EOF'
name: my_app
environment:
  sdk: '>=3.2.0 <4.0.0'
EOF
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"3.2.0"* ]] || false
}

@test "dart: labels SDK constraint version with >= prefix not v prefix" {
  cat > "$FAKE_PROJ/pubspec.yaml" <<'EOF'
name: my_app
environment:
  sdk: '>=3.4.0 <4.0.0'
EOF
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *">=3.4.0"* ]] || false
}

@test "dart: shows Flutter segment when flutter SDK dependency present" {
  cat > "$FAKE_PROJ/pubspec.yaml" <<'EOF'
name: my_flutter_app
environment:
  sdk: '>=3.0.0 <4.0.0'
dependencies:
  flutter:
    sdk: flutter
EOF
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Dart"* ]] || false
  [[ "$BAR_OUTPUT" == *"Flutter"* ]] || false
}

@test "dart: no Flutter segment for plain Dart project" {
  cat > "$FAKE_PROJ/pubspec.yaml" <<'EOF'
name: my_dart_lib
environment:
  sdk: '>=3.0.0 <4.0.0'
dependencies:
  http: ^1.0.0
EOF
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Dart"* ]] || false
  [[ "$BAR_OUTPUT" != *"Flutter"* ]] || false
}

@test "dart: renders flutter_test when present in pubspec" {
  printf 'name: x\ndev_dependencies:\n  flutter_test:\n    sdk: flutter\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"flutter_test"* ]] || false
}

@test "dart: flutter_test suppresses test package when both present" {
  printf 'name: x\ndev_dependencies:\n  test: ^1.24.0\n  flutter_test:\n    sdk: flutter\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"flutter_test"* ]] || false
  # Confirm the standalone "test" segment is NOT emitted by checking the segment
  # appears exactly once (as "flutter_test"), not twice.
  test_count=$(grep -o "test" <<< "$BAR_OUTPUT" | wc -l)
  [ "$test_count" -eq 1 ]
}

@test "dart: renders riverpod when present" {
  printf 'name: x\ndependencies:\n  flutter_riverpod: ^2.5.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Riverpod"* ]] || false
}

@test "dart: renders bloc when present" {
  printf 'name: x\ndependencies:\n  flutter_bloc: ^8.1.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"BLoC"* ]] || false
}

@test "dart: renders dio when present" {
  printf 'name: x\ndependencies:\n  dio: ^5.4.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Dio"* ]] || false
}

@test "dart: renders very_good_analysis when present" {
  printf 'name: x\ndev_dependencies:\n  very_good_analysis: ^5.0.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"very_good_analysis"* ]] || false
}

@test "dart: renders go_router when present" {
  printf 'name: x\ndependencies:\n  go_router: ^13.0.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"go_router"* ]] || false
}

@test "dart: renders get_it when present" {
  printf 'name: x\ndependencies:\n  get_it: ^7.6.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"get_it"* ]] || false
}

@test "dart: renders Mocktail when present" {
  printf 'name: x\ndev_dependencies:\n  mocktail: ^1.0.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Mocktail"* ]] || false
}

@test "dart: Mocktail shown alongside flutter_test" {
  printf 'name: x\ndev_dependencies:\n  flutter_test:\n    sdk: flutter\n  mocktail: ^1.0.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"flutter_test"* ]] || false
  [[ "$BAR_OUTPUT" == *"Mocktail"* ]] || false
}

@test "dart: renders Freezed when freezed_annotation present" {
  printf 'name: x\ndependencies:\n  freezed_annotation: ^2.4.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Freezed"* ]] || false
}

@test "dart: renders Freezed when freezed dev dep present" {
  printf 'name: x\ndev_dependencies:\n  freezed: ^2.5.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Freezed"* ]] || false
}

@test "dart: renders Drift when present" {
  printf 'name: x\ndependencies:\n  drift: ^2.14.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Drift"* ]] || false
}

@test "dart: Drift appears after Freezed in output" {
  printf 'name: x\ndependencies:\n  freezed_annotation: ^2.4.0\n  drift: ^2.14.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  freezed_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Freezed' | head -1 | cut -d: -f1)
  drift_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Drift' | head -1 | cut -d: -f1)
  [ "$freezed_pos" -lt "$drift_pos" ]
}

@test "dart: slot 4 add-ons appear before slot 5 testing" {
  printf 'name: x\ndependencies:\n  dio: ^5.4.0\ndev_dependencies:\n  flutter_test:\n    sdk: flutter\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  dio_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Dio' | head -1 | cut -d: -f1)
  test_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'flutter_test' | head -1 | cut -d: -f1)
  [ "$dio_pos" -lt "$test_pos" ]
}

# ── Flutter SDK from FVM ─────────────────────────────────────────────────────

@test "dart: renders Flutter version from .fvmrc" {
  printf 'name: app\nenvironment:\n  sdk: ">=3.0.0 <4.0.0"\ndependencies:\n  flutter:\n    sdk: flutter\n' > "$FAKE_PROJ/pubspec.yaml"
  printf '{"flutter": "3.24.3"}\n' > "$FAKE_PROJ/.fvmrc"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Flutter v3.24.3"* ]] || false
}

@test "dart: renders Flutter version from legacy .fvm/fvm_config.json" {
  printf 'name: app\nenvironment:\n  sdk: ">=3.0.0 <4.0.0"\ndependencies:\n  flutter:\n    sdk: flutter\n' > "$FAKE_PROJ/pubspec.yaml"
  mkdir -p "$FAKE_PROJ/.fvm"
  printf '{"flutterSdkVersion": "3.10.6", "flavors": {}}\n' > "$FAKE_PROJ/.fvm/fvm_config.json"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Flutter v3.10.6"* ]] || false
}

@test "dart: .fvmrc wins over legacy .fvm/fvm_config.json" {
  printf 'name: app\nenvironment:\n  sdk: ">=3.0.0 <4.0.0"\ndependencies:\n  flutter:\n    sdk: flutter\n' > "$FAKE_PROJ/pubspec.yaml"
  printf '{"flutter": "3.24.3"}\n' > "$FAKE_PROJ/.fvmrc"
  mkdir -p "$FAKE_PROJ/.fvm"
  printf '{"flutterSdkVersion": "3.10.6"}\n' > "$FAKE_PROJ/.fvm/fvm_config.json"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Flutter v3.24.3"* ]] || false
  [[ "$BAR_OUTPUT" != *"3.10.6"* ]] || false
}

@test "dart: renders an FVM channel pin without a v prefix" {
  printf 'name: app\nenvironment:\n  sdk: ">=3.0.0 <4.0.0"\ndependencies:\n  flutter:\n    sdk: flutter\n' > "$FAKE_PROJ/pubspec.yaml"
  printf '{"flutter": "stable"}\n' > "$FAKE_PROJ/.fvmrc"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Flutter stable"* ]] || false
  [[ "$BAR_OUTPUT" != *"vstable"* ]] || false
}

@test "dart: .fvmrc shows the Flutter segment even without a flutter SDK dep" {
  printf 'name: app\nenvironment:\n  sdk: ">=3.0.0 <4.0.0"\n' > "$FAKE_PROJ/pubspec.yaml"
  printf '{"flutter": "3.24.3"}\n' > "$FAKE_PROJ/.fvmrc"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Flutter v3.24.3"* ]] || false
}

# ── Slot 2: Melos ────────────────────────────────────────────────────────────

@test "dart: renders Melos from melos.yaml" {
  printf 'name: app\nenvironment:\n  sdk: ">=3.0.0 <4.0.0"\n' > "$FAKE_PROJ/pubspec.yaml"
  printf 'name: workspace\npackages:\n  - packages/**\n' > "$FAKE_PROJ/melos.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Melos"* ]] || false
}

@test "dart: renders Melos from a melos dev dependency" {
  printf 'name: app\ndev_dependencies:\n  melos: ^6.1.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Melos"* ]] || false
}

@test "dart: renders Melos from a top-level melos: key in pubspec.yaml" {
  printf 'name: workspace\nworkspace:\n  - packages/a\nmelos:\n  scripts:\n    analyze: dart analyze .\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Melos"* ]] || false
}


@test "dart: Melos sits in slot 2, before Flutter (slot 3) and slot-4 add-ons" {
  printf 'name: app\ndependencies:\n  flutter:\n    sdk: flutter\n  dio: ^5.0.0\n' > "$FAKE_PROJ/pubspec.yaml"
  printf 'name: workspace\n' > "$FAKE_PROJ/melos.yaml"
  bar_run dart "$FAKE_PROJ"
  local flutter melos dio
  flutter=${BAR_OUTPUT%%Flutter*}
  melos=${BAR_OUTPUT%%Melos*}
  dio=${BAR_OUTPUT%%Dio*}
  [[ "$BAR_OUTPUT" == *"Melos"* ]] || false
  [[ "$BAR_OUTPUT" == *"Flutter"* ]] || false
  [[ ${#melos} -lt ${#flutter} ]] || false
  [[ ${#flutter} -lt ${#dio} ]] || false
}

# ── Dependency versions (POSIX awk, works with macOS BSD awk) ─────────────────

@test "dart: renders a locked dependency version from pubspec.lock" {
  printf 'name: app\ndependencies:\n  dio: ^5.0.0\n' > "$FAKE_PROJ/pubspec.yaml"
  printf 'packages:\n  dio:\n    dependency: "direct main"\n    description:\n      name: dio\n      url: "https://pub.dev"\n    source: hosted\n    version: "5.4.3+1"\nsdks:\n  dart: ">=3.0.0 <4.0.0"\n' > "$FAKE_PROJ/pubspec.lock"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Dio v5.4.3"* ]] || false
  [[ "$BAR_OUTPUT" != *"v5.0.0"* ]] || false
}

@test "dart: renders a dependency constraint version from pubspec.yaml without a lock" {
  printf 'name: app\ndependencies:\n  go_router: ^14.2.0\n' > "$FAKE_PROJ/pubspec.yaml"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"go_router v14.2.0"* ]] || false
}

@test "dart: renders the Melos version from pubspec.lock" {
  printf 'name: app\ndev_dependencies:\n  melos: ^6.1.0\n' > "$FAKE_PROJ/pubspec.yaml"
  printf 'packages:\n  melos:\n    dependency: "direct dev"\n    source: hosted\n    version: "6.2.0"\n' > "$FAKE_PROJ/pubspec.lock"
  bar_run dart "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Melos v6.2.0"* ]] || false
}

# ── Config files at the project root (SIGNAL_DIR subdirectory) ───────────────

@test "dart: finds melos.yaml at the workspace root" {
  mkdir -p "$FAKE_PROJ/packages/app"
  printf 'name: app\n' > "$FAKE_PROJ/packages/app/pubspec.yaml"
  printf 'name: workspace\npackages:\n  - packages/**\n' > "$FAKE_PROJ/melos.yaml"
  bar_run dart "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/packages/app"
  [[ "$BAR_OUTPUT" == *"Melos"* ]] || false
}
