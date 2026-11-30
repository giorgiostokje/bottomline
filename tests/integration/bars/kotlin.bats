#!/usr/bin/env bats
# Integration tests for the kotlin bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

# ── Guard tests ───────────────────────────────────────────────────────────────

@test "kotlin: exits silently when no build.gradle.kts" {
  bar_run kotlin "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "kotlin: exits silently when build.gradle.kts has no kotlin plugin" {
  # Java Gradle project using Kotlin DSL for config only — no kotlin() plugin
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    java
    application
}

dependencies {
    implementation("org.apache.commons:commons-lang3:3.12.0")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

# ── Slot 1: Runtime ───────────────────────────────────────────────────────────

@test "kotlin: renders Kotlin when kotlin plugin present" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
    application
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin"* ]] || false
}

@test "kotlin: renders Kotlin version from kotlin(jvm) plugin declaration" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
    application
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin"* ]] || false
  [[ "$BAR_OUTPUT" == *"1.9.22"* ]] || false
}

@test "kotlin: renders Kotlin version from org.jetbrains.kotlin plugin declaration" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    id("org.jetbrains.kotlin.jvm") version "2.0.0"
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin"* ]] || false
  [[ "$BAR_OUTPUT" == *"2.0.0"* ]] || false
}

@test "kotlin: renders Kotlin without version when version not found" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm")
    application
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin"* ]] || false
}

# ── Slot 2: Build tool ────────────────────────────────────────────────────────

@test "kotlin: always renders Gradle" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Gradle"* ]] || false
}

@test "kotlin: renders Gradle version from wrapper properties" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}
EOF
  mkdir -p "$FAKE_PROJ/gradle/wrapper"
  cat > "$FAKE_PROJ/gradle/wrapper/gradle-wrapper.properties" <<'EOF'
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
distributionUrl=https\://services.gradle.org/distributions/gradle-8.5-bin.zip
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Gradle"* ]] || false
  [[ "$BAR_OUTPUT" == *"8.5"* ]] || false
}

# ── Slot 3: Framework ─────────────────────────────────────────────────────────

@test "kotlin: renders Ktor when detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
    application
}

dependencies {
    implementation("io.ktor:ktor-server-core:2.3.7")
    implementation("io.ktor:ktor-server-netty:2.3.7")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Ktor"* ]] || false
  [[ "$BAR_OUTPUT" == *"2.3.7"* ]] || false
}

@test "kotlin: renders Spring Boot when detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
    id("org.springframework.boot") version "3.2.1"
    id("io.spring.dependency-management") version "1.1.4"
}

dependencies {
    implementation("org.springframework.boot:spring-boot-starter-web")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Spring Boot"* ]] || false
}

@test "kotlin: Ktor takes priority over Spring Boot when both present" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
    id("org.springframework.boot") version "3.2.1"
}

dependencies {
    implementation("io.ktor:ktor-server-core:2.3.7")
    implementation("org.springframework.boot:spring-boot-starter-web")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Ktor"* ]] || false
  [[ "$BAR_OUTPUT" != *"Spring Boot"* ]] || false
}

# ── Slot 5: Testing ───────────────────────────────────────────────────────────

@test "kotlin: renders Kotest when detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    testImplementation("io.kotest:kotest-runner-junit5:5.8.0")
    testImplementation("io.kotest:kotest-assertions-core:5.8.0")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotest"* ]] || false
  [[ "$BAR_OUTPUT" == *"5.8.0"* ]] || false
}

@test "kotlin: renders JUnit 5 when detected (no Kotest)" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    testImplementation("org.junit.jupiter:junit-jupiter:5.10.0")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"JUnit 5"* ]] || false
}

@test "kotlin: Kotest suppresses JUnit5 when both present" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    testImplementation("io.kotest:kotest-runner-junit5:5.8.0")
    testImplementation("org.junit.jupiter:junit-jupiter:5.10.0")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotest"* ]] || false
  [[ "$BAR_OUTPUT" != *"JUnit 5"* ]] || false
}

@test "kotlin: MockK shows alongside Kotest (different purpose, not suppressed)" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    testImplementation("io.kotest:kotest-runner-junit5:5.8.0")
    testImplementation("io.mockk:mockk:1.13.8")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotest"* ]] || false
  [[ "$BAR_OUTPUT" == *"MockK"* ]] || false
}

# ── Slot 6: Tooling ───────────────────────────────────────────────────────────

@test "kotlin: renders Detekt when detected via build.gradle.kts" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
    id("io.gitlab.arturbosch.detekt") version "1.23.4"
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Detekt"* ]] || false
}

@test "kotlin: renders Detekt when detected via config file" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}
EOF
  touch "$FAKE_PROJ/detekt.yml"
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Detekt"* ]] || false
}

@test "kotlin: renders ktlint when detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
    id("org.jlleitschuh.gradle.ktlint") version "12.1.0"
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ktlint"* ]] || false
}

@test "kotlin: renders Detekt before ktlint when both present" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
    id("io.gitlab.arturbosch.detekt") version "1.23.4"
    id("org.jlleitschuh.gradle.ktlint") version "12.1.0"
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Detekt"* ]] || false
  [[ "$BAR_OUTPUT" == *"ktlint"* ]] || false
  # Detekt must appear before ktlint in the output
  detekt_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Detekt' | head -1 | cut -d: -f1)
  ktlint_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'ktlint' | head -1 | cut -d: -f1)
  [[ "$detekt_pos" -lt "$ktlint_pos" ]] || false
}

# ── Slot 4: Add-ons ──────────────────────────────────────────────────────────

@test "kotlin: renders Koin when koin-core detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    implementation("io.insert-koin:koin-core:3.5.3")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Koin"* ]] || false
}

@test "kotlin: renders Koin when koin-android detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    implementation("io.insert-koin:koin-android:3.5.3")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Koin"* ]] || false
}

@test "kotlin: renders Arrow when arrow-core detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    implementation("io.arrow-kt:arrow-core:1.2.1")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Arrow"* ]] || false
}

@test "kotlin: renders both Koin and Arrow when both detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    implementation("io.insert-koin:koin-core:3.5.3")
    implementation("io.arrow-kt:arrow-core:1.2.1")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Koin"* ]] || false
  [[ "$BAR_OUTPUT" == *"Arrow"* ]] || false
}

@test "kotlin: add-ons appear between framework and testing slots" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    implementation("io.ktor:ktor-server-core:2.3.7")
    implementation("io.insert-koin:koin-core:3.5.3")
    implementation("io.arrow-kt:arrow-core:1.2.1")
    testImplementation("io.kotest:kotest-runner-junit5:5.8.0")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  ktor_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Ktor' | head -1 | cut -d: -f1)
  koin_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Koin' | head -1 | cut -d: -f1)
  arrow_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Arrow' | head -1 | cut -d: -f1)
  kotest_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Kotest' | head -1 | cut -d: -f1)
  [[ "$ktor_pos" -lt "$koin_pos" ]] || false
  [[ "$arrow_pos" -lt "$kotest_pos" ]] || false
}

# ── Slot 6: Tooling (extended) ────────────────────────────────────────────────

@test "kotlin: renders Exposed when exposed-core detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    implementation("org.jetbrains.exposed:exposed-core:0.47.0")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Exposed"* ]] || false
}

@test "kotlin: renders kotlinx-serialization when kotlinx-serialization-json detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}

dependencies {
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.6.2")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"kotlinx-serialization"* ]] || false
}

@test "kotlin: renders kotlinx-serialization when plugin.serialization detected" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
    kotlin("plugin.serialization") version "1.9.22"
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"kotlinx-serialization"* ]] || false
}

@test "kotlin: slot 6 sub-order is Detekt ktlint Exposed kotlinx-serialization" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
    id("io.gitlab.arturbosch.detekt") version "1.23.4"
    id("org.jlleitschuh.gradle.ktlint") version "12.1.0"
}

dependencies {
    implementation("org.jetbrains.exposed:exposed-core:0.47.0")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.6.2")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  detekt_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Detekt' | head -1 | cut -d: -f1)
  ktlint_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'ktlint' | head -1 | cut -d: -f1)
  exposed_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Exposed' | head -1 | cut -d: -f1)
  serial_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'kotlinx-serialization' | head -1 | cut -d: -f1)
  [[ "$detekt_pos" -lt "$ktlint_pos" ]] || false
  [[ "$ktlint_pos" -lt "$exposed_pos" ]] || false
  [[ "$exposed_pos" -lt "$serial_pos" ]] || false
}

# ── Slot 3: Kotlin Multiplatform, Android, Jetpack Compose ───────────────────

@test "kotlin: renders when root uses version-catalog Kotlin plugin aliases" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.kotlin.android) apply false
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Android"* ]] || return 1
}

@test "kotlin: renders Android from com.android.application in app module" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("android") version "2.0.21" apply false
}
EOF
  mkdir -p "$FAKE_PROJ/app"
  cat > "$FAKE_PROJ/app/build.gradle.kts" <<'EOF'
plugins {
    id("com.android.application")
    kotlin("android")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Android"* ]] || return 1
}

@test "kotlin: renders Android from com.android.library in a Groovy module" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("android") version "2.0.21" apply false
}
EOF
  mkdir -p "$FAKE_PROJ/lib"
  printf "plugins {\n    id 'com.android.library'\n}\n" > "$FAKE_PROJ/lib/build.gradle"
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Android"* ]] || return 1
}

@test "kotlin: no Android, Compose or Multiplatform for a JVM project" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "1.9.22"
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Android"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"Compose"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"Multiplatform"* ]] || return 1
}

@test "kotlin: renders Jetpack Compose from buildFeatures compose = true in app module" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("android") version "1.9.22" apply false
}
EOF
  mkdir -p "$FAKE_PROJ/app"
  cat > "$FAKE_PROJ/app/build.gradle.kts" <<'EOF'
android {
    buildFeatures {
        compose = true
    }
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Jetpack Compose"* ]] || return 1
}

@test "kotlin: renders Jetpack Compose from androidx.compose in the version catalog" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    alias(libs.plugins.kotlin.android) apply false
}
EOF
  mkdir -p "$FAKE_PROJ/gradle"
  cat > "$FAKE_PROJ/gradle/libs.versions.toml" <<'EOF'
[libraries]
androidx-compose-bom = { group = "androidx.compose", name = "compose-bom", version.ref = "composeBom" }
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Jetpack Compose"* ]] || return 1
}

@test "kotlin: renders Jetpack Compose from the Kotlin Compose compiler plugin" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "2.0.21"
    id("org.jetbrains.kotlin.plugin.compose") version "2.0.21"
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Jetpack Compose"* ]] || return 1
}

@test "kotlin: renders Kotlin Multiplatform from kotlin(multiplatform)" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("multiplatform") version "2.0.21"
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin Multiplatform"* ]] || return 1
}

@test "kotlin: renders Kotlin Multiplatform from catalog alias in shared module" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    alias(libs.plugins.kotlinMultiplatform) apply false
}
EOF
  mkdir -p "$FAKE_PROJ/shared"
  cat > "$FAKE_PROJ/shared/build.gradle.kts" <<'EOF'
plugins {
    alias(libs.plugins.kotlinMultiplatform)
    alias(libs.plugins.androidLibrary)
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin Multiplatform"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Android"* ]] || return 1
}

@test "kotlin: slot 3 order is Multiplatform, Android, Compose, then Ktor, before add-ons" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("multiplatform") version "2.0.21"
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose") version "2.0.21"
}
dependencies {
    implementation("io.ktor:ktor-client-core:2.3.7")
    implementation("io.insert-koin:koin-core:3.5.3")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  local labels=(Gradle "Kotlin Multiplatform" Android "Jetpack Compose" Ktor Koin)
  local prev=-1 pos l
  for l in "${labels[@]}"; do
    pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo "$l" | head -1 | cut -d: -f1)
    [[ -n "$pos" ]] || { echo "missing: $l"; return 1; }
    [[ "$pos" -gt "$prev" ]] || { echo "out of order: $l"; return 1; }
    prev=$pos
  done
}

# ── Module build files and the version catalog ────────────────────────────────

@test "kotlin: reads Kotlin version, Ktor, Koin, Kotest, MockK from the app module" {
  cat > "$FAKE_PROJ/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") apply false
}
EOF
  mkdir -p "$FAKE_PROJ/app"
  cat > "$FAKE_PROJ/app/build.gradle.kts" <<'EOF'
plugins {
    kotlin("jvm") version "2.0.21"
}
dependencies {
    implementation("io.ktor:ktor-server-core:2.3.7")
    implementation("io.insert-koin:koin-core:3.5.3")
    implementation("io.arrow-kt:arrow-core:1.2.1")
    testImplementation("io.kotest:kotest-runner-junit5:5.8.0")
    testImplementation("io.mockk:mockk:1.13.8")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin v2.0.21"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Ktor v2.3.7"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Koin"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Arrow"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Kotest v5.8.0"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"MockK v1.13.8"* ]] || return 1
}

@test "kotlin: reads Spring Boot and JUnit 5 from a module" {
  printf 'plugins {\n    kotlin("jvm") version "1.9.22"\n}\n' > "$FAKE_PROJ/build.gradle.kts"
  mkdir -p "$FAKE_PROJ/server"
  cat > "$FAKE_PROJ/server/build.gradle.kts" <<'EOF'
plugins {
    id("org.springframework.boot") version "3.2.1"
}
dependencies {
    testImplementation("org.junit.jupiter:junit-jupiter:5.10.1")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Spring Boot v3.2.1"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"JUnit 5 v5.10.1"* ]] || return 1
}

@test "kotlin: reads Detekt, ktlint, Exposed, kotlinx-serialization from a module" {
  printf 'plugins {\n    kotlin("jvm") version "1.9.22"\n}\n' > "$FAKE_PROJ/build.gradle.kts"
  mkdir -p "$FAKE_PROJ/core"
  cat > "$FAKE_PROJ/core/build.gradle.kts" <<'EOF'
plugins {
    id("io.gitlab.arturbosch.detekt") version "1.23.4"
    id("org.jlleitschuh.gradle.ktlint") version "12.1.0"
    kotlin("plugin.serialization")
}
dependencies {
    implementation("org.jetbrains.exposed:exposed-core:0.47.0")
}
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Detekt v1.23.4"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"ktlint v12.1.0"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Exposed"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"kotlinx-serialization"* ]] || return 1
}

@test "kotlin: no module segments when modules do not declare them" {
  printf 'plugins {\n    kotlin("jvm") version "1.9.22"\n}\n' > "$FAKE_PROJ/build.gradle.kts"
  mkdir -p "$FAKE_PROJ/app"
  printf 'dependencies {\n    implementation("org.apache.commons:commons-lang3:3.12.0")\n}\n' > "$FAKE_PROJ/app/build.gradle.kts"
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Ktor"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"MockK"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"Kotest"* ]] || return 1
}

@test "kotlin: Kotlin version from the catalog plugin entry (version.ref)" {
  printf 'plugins {\n    alias(libs.plugins.kotlin.jvm)\n}\n' > "$FAKE_PROJ/build.gradle.kts"
  mkdir -p "$FAKE_PROJ/gradle"
  cat > "$FAKE_PROJ/gradle/libs.versions.toml" <<'EOF'
[versions]
kt = "2.1.0"

[plugins]
kotlin-jvm = { id = "org.jetbrains.kotlin.jvm", version.ref = "kt" }
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin v2.1.0"* ]] || return 1
}

@test "kotlin: Kotlin version from the catalog [versions] kotlin key" {
  printf 'plugins {\n    alias(libs.plugins.kotlin.android)\n}\n' > "$FAKE_PROJ/build.gradle.kts"
  mkdir -p "$FAKE_PROJ/gradle"
  printf '[versions]\nagp = "8.5.0"\nkotlin = "2.0.20"\n' > "$FAKE_PROJ/gradle/libs.versions.toml"
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin v2.0.20"* ]] || return 1
}

@test "kotlin: build-file Kotlin version wins over the catalog" {
  printf 'plugins {\n    kotlin("jvm") version "1.9.22"\n}\n' > "$FAKE_PROJ/build.gradle.kts"
  mkdir -p "$FAKE_PROJ/gradle"
  printf '[versions]\nkotlin = "2.0.20"\n' > "$FAKE_PROJ/gradle/libs.versions.toml"
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Kotlin v1.9.22"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"2.0.20"* ]] || return 1
}

@test "kotlin: library segments and versions from the version catalog" {
  printf 'plugins {\n    alias(libs.plugins.kotlin.jvm)\n    alias(libs.plugins.detekt)\n}\n' > "$FAKE_PROJ/build.gradle.kts"
  mkdir -p "$FAKE_PROJ/gradle"
  cat > "$FAKE_PROJ/gradle/libs.versions.toml" <<'EOF'
[versions]
kotlin = "2.0.21"
ktor = "2.3.12"
detekt = "1.23.6"

[libraries]
ktor-server-core = { module = "io.ktor:ktor-server-core", version.ref = "ktor" }
mockk = { module = "io.mockk:mockk", version = "1.13.11" }
kotest-runner = "io.kotest:kotest-runner-junit5:5.9.1"

[plugins]
kotlin-jvm = { id = "org.jetbrains.kotlin.jvm", version.ref = "kotlin" }
detekt = { id = "io.gitlab.arturbosch.detekt", version.ref = "detekt" }
EOF
  bar_run kotlin "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Ktor v2.3.12"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"MockK v1.13.11"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Kotest v5.9.1"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Detekt v1.23.6"* ]] || return 1
}

# ── BOTTOMLINE_SIGNAL_DIR: config file beside a manifest in a subdirectory ───

@test "kotlin: renders Detekt from a config file in the SIGNAL_DIR subdirectory" {
  mkdir -p "$FAKE_PROJ/app"
  printf 'plugins {\n    kotlin("jvm") version "1.9.22"\n}\n' > "$FAKE_PROJ/app/build.gradle.kts"
  touch "$FAKE_PROJ/app/detekt.yml"
  bar_run kotlin "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/app"
  [[ "$BAR_OUTPUT" == *"Detekt"* ]] || false
}
