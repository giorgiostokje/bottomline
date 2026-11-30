#!/usr/bin/env bats
# Integration tests for the java bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "java: exits silently when no build files" {
  bar_run java "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "java: renders Maven when pom.xml exists" {
  printf '<project><modelVersion>4.0.0</modelVersion></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Maven"* ]] || false
}

@test "java: renders Gradle when build.gradle exists" {
  printf "plugins { id 'java' }\n" > "$FAKE_PROJ/build.gradle"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Gradle"* ]] || false
}

@test "java: renders Spring Boot from pom.xml" {
  cat > "$FAKE_PROJ/pom.xml" <<'EOF'
<project>
  <parent>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-parent</artifactId>
    <version>3.2.0</version>
  </parent>
</project>
EOF
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Spring Boot"* ]] || false
}

@test "java: renders JUnit 5 when in pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.junit.jupiter</groupId><artifactId>junit-jupiter</artifactId><version>5.10.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"JUnit 5"* ]] || false
}

@test "java: JUnit 5 suppresses JUnit 4 when both present" {
  printf '<project><dependencies><dependency><groupId>junit</groupId><artifactId>junit</artifactId><version>4.13.2</version></dependency><dependency><groupId>org.junit.jupiter</groupId><artifactId>junit-jupiter</artifactId><version>5.10.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"JUnit 5"* ]] || false
  [[ "$BAR_OUTPUT" != *"JUnit 4"* ]] || false
}

@test "java: renders TestNG when in pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.testng</groupId><artifactId>testng</artifactId><version>7.8.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"TestNG"* ]] || false
}

@test "java: renders Lombok when in pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.projectlombok</groupId><artifactId>lombok</artifactId><version>1.18.30</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Lombok"* ]] || false
}

@test "java: renders Checkstyle when in pom.xml" {
  printf '<project><build><plugins><plugin><artifactId>maven-checkstyle-plugin</artifactId></plugin></plugins></build></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Checkstyle"* ]] || false
}

@test "java: renders SpotBugs when in pom.xml" {
  printf '<project><build><plugins><plugin><artifactId>spotbugs-maven-plugin</artifactId></plugin></plugins></build></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SpotBugs"* ]] || false
}

@test "java: renders Mockito when mockito-core in pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.mockito</groupId><artifactId>mockito-core</artifactId><version>5.8.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Mockito"* ]] || false
}

@test "java: renders Mockito when mockito-junit-jupiter in pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.mockito</groupId><artifactId>mockito-junit-jupiter</artifactId><version>5.8.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Mockito"* ]] || false
}

@test "java: renders Mockito from build.gradle" {
  printf "dependencies { testImplementation 'org.mockito:mockito-core:5.8.0' }\n" > "$FAKE_PROJ/build.gradle"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Mockito"* ]] || false
}

@test "java: Mockito shown alongside JUnit 5" {
  printf '<project><dependencies><dependency><groupId>org.junit.jupiter</groupId><artifactId>junit-jupiter</artifactId><version>5.10.0</version></dependency><dependency><groupId>org.mockito</groupId><artifactId>mockito-core</artifactId><version>5.8.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"JUnit 5"* ]] || false
  [[ "$BAR_OUTPUT" == *"Mockito"* ]] || false
}

@test "java: renders Hibernate when hibernate-core in pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.hibernate</groupId><artifactId>hibernate-core</artifactId><version>6.4.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Hibernate"* ]] || false
}

@test "java: renders Hibernate when spring-boot-starter-data-jpa in pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-data-jpa</artifactId></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Hibernate"* ]] || false
}

@test "java: renders Hibernate from build.gradle" {
  printf "dependencies { implementation 'org.hibernate:hibernate-core:6.4.0.Final' }\n" > "$FAKE_PROJ/build.gradle"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Hibernate"* ]] || false
}

@test "java: renders Flyway when flyway-core in pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.flywaydb</groupId><artifactId>flyway-core</artifactId><version>10.4.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Flyway"* ]] || false
}

@test "java: renders Flyway from build.gradle" {
  printf "dependencies { implementation 'org.flywaydb:flyway-core:10.4.0' }\n" > "$FAKE_PROJ/build.gradle"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Flyway"* ]] || false
}

@test "java: renders Liquibase when liquibase-core in pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.liquibase</groupId><artifactId>liquibase-core</artifactId><version>4.25.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Liquibase"* ]] || false
}

@test "java: renders Liquibase from build.gradle" {
  printf "dependencies { implementation 'org.liquibase:liquibase-core:4.25.0' }\n" > "$FAKE_PROJ/build.gradle"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Liquibase"* ]] || false
}

@test "java: Liquibase suppressed when Flyway also present" {
  printf '<project><dependencies><dependency><groupId>org.flywaydb</groupId><artifactId>flyway-core</artifactId><version>10.4.0</version></dependency><dependency><groupId>org.liquibase</groupId><artifactId>liquibase-core</artifactId><version>4.25.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Flyway"* ]] || false
  [[ "$BAR_OUTPUT" != *"Liquibase"* ]] || false
}

@test "java: Hibernate appears before Flyway in slot ordering" {
  printf '<project><dependencies><dependency><groupId>org.hibernate</groupId><artifactId>hibernate-core</artifactId><version>6.4.0</version></dependency><dependency><groupId>org.flywaydb</groupId><artifactId>flyway-core</artifactId><version>10.4.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  hib_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Hibernate' | head -1 | cut -d: -f1)
  fly_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo 'Flyway' | head -1 | cut -d: -f1)
  [[ -n "$hib_pos" ]] && [[ -n "$fly_pos" ]] && [[ "$hib_pos" -lt "$fly_pos" ]] || false
}

@test "java: renders Flyway when present without Liquibase" {
  printf '<project><dependencies><dependency><groupId>org.flywaydb</groupId><artifactId>flyway-core</artifactId><version>10.4.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Flyway"* ]] || false
  [[ "$BAR_OUTPUT" != *"Liquibase"* ]] || false
}

# ── Slot 5: AssertJ, Testcontainers, ArchUnit, JaCoCo ────────────────────────

@test "java: renders AssertJ when assertj-core in pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.assertj</groupId><artifactId>assertj-core</artifactId><version>3.25.3</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"AssertJ"* ]] || return 1
}

@test "java: renders Testcontainers when org.testcontainers in build.gradle" {
  printf "plugins { id 'java' }\ndependencies { testImplementation 'org.testcontainers:postgresql:1.19.7' }\n" > "$FAKE_PROJ/build.gradle"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Testcontainers"* ]] || return 1
}

@test "java: renders ArchUnit when archunit in pom.xml" {
  printf '<project><dependencies><dependency><groupId>com.tngtech.archunit</groupId><artifactId>archunit-junit5</artifactId><version>1.2.1</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ArchUnit"* ]] || return 1
}

@test "java: renders JaCoCo when jacoco plugin in build.gradle.kts" {
  printf 'plugins {\n    java\n    jacoco\n}\n' > "$FAKE_PROJ/build.gradle.kts"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"JaCoCo"* ]] || return 1
}

@test "java: no AssertJ, Testcontainers, ArchUnit or JaCoCo when absent" {
  printf '<project><dependencies><dependency><groupId>org.junit.jupiter</groupId><artifactId>junit-jupiter</artifactId></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"AssertJ"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"Testcontainers"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"ArchUnit"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"JaCoCo"* ]] || return 1
}

# ── Slot 6: Error Prone, Spotless ─────────────────────────────────────────────

@test "java: renders Error Prone with version from pom.xml" {
  printf '<project><dependencies><dependency><groupId>com.google.errorprone</groupId><artifactId>error_prone_core</artifactId><version>2.24.1</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Error Prone v2.24.1"* ]] || return 1
}

@test "java: renders Error Prone from net.ltgt.errorprone Gradle plugin" {
  printf 'plugins {\n    java\n    id("net.ltgt.errorprone") version "3.1.0"\n}\n' > "$FAKE_PROJ/build.gradle.kts"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Error Prone"* ]] || return 1
}

@test "java: renders Spotless with version from Gradle plugin" {
  printf 'plugins {\n    java\n    id("com.diffplug.spotless") version "6.25.0"\n}\n' > "$FAKE_PROJ/build.gradle.kts"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Spotless v6.25.0"* ]] || return 1
}

@test "java: no Error Prone or Spotless when absent" {
  printf '<project><build><plugins><plugin><artifactId>maven-checkstyle-plugin</artifactId></plugin></plugins></build></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"Error Prone"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"Spotless"* ]] || return 1
}

@test "java: new testing and analysis segments follow slot order" {
  cat > "$FAKE_PROJ/pom.xml" <<'EOF'
<project>
  <dependencies>
    <dependency><artifactId>junit-jupiter</artifactId></dependency>
    <dependency><artifactId>mockito-core</artifactId></dependency>
    <dependency><artifactId>assertj-core</artifactId></dependency>
    <dependency><groupId>org.testcontainers</groupId><artifactId>junit-jupiter</artifactId></dependency>
    <dependency><artifactId>archunit</artifactId></dependency>
    <dependency><artifactId>error_prone_core</artifactId></dependency>
    <dependency><groupId>org.projectlombok</groupId><artifactId>lombok</artifactId></dependency>
  </dependencies>
  <build><plugins>
    <plugin><artifactId>jacoco-maven-plugin</artifactId></plugin>
    <plugin><artifactId>maven-pmd-plugin</artifactId></plugin>
    <plugin><artifactId>spotless-maven-plugin</artifactId></plugin>
  </plugins></build>
</project>
EOF
  bar_run java "$FAKE_PROJ"
  local labels=("JUnit 5" Mockito AssertJ Testcontainers ArchUnit JaCoCo PMD "Error Prone" Spotless Lombok)
  local prev=-1 pos l
  for l in "${labels[@]}"; do
    pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo "$l" | head -1 | cut -d: -f1)
    [[ -n "$pos" ]] || { echo "missing: $l"; return 1; }
    [[ "$pos" -gt "$prev" ]] || { echo "out of order: $l"; return 1; }
    prev=$pos
  done
}

# ── _pom_dep_version: single-line pom ─────────────────────────────────────────

@test "java: tool versions from a single-line pom.xml" {
  printf '<project><dependencies><dependency><groupId>org.junit.jupiter</groupId><artifactId>junit-jupiter</artifactId><version>5.10.0</version></dependency><dependency><groupId>com.google.errorprone</groupId><artifactId>error_prone_core</artifactId><version>2.24.1</version></dependency></dependencies><build><plugins><plugin><artifactId>maven-checkstyle-plugin</artifactId><version>3.3.1</version></plugin><plugin><artifactId>spotless-maven-plugin</artifactId><version>2.43.0</version></plugin></plugins></build></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Checkstyle v3.3.1"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Error Prone v2.24.1"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Spotless v2.43.0"* ]] || return 1
}

@test "java: tool version from a multi-line pom.xml still read" {
  cat > "$FAKE_PROJ/pom.xml" <<'EOF'
<project>
  <build>
    <plugins>
      <plugin>
        <groupId>org.apache.maven.plugins</groupId>
        <artifactId>maven-pmd-plugin</artifactId>
        <version>3.21.2</version>
      </plugin>
      <plugin>
        <artifactId>spotless-maven-plugin</artifactId>
      </plugin>
    </plugins>
  </build>
</project>
EOF
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"PMD v3.21.2"* ]] || return 1
  [[ "$BAR_OUTPUT" == *"Spotless"* ]] || return 1
  [[ "$BAR_OUTPUT" != *"Spotless v"* ]] || return 1
}

# ── Fix round 4 ───────────────────────────────────────────────────────────────

@test "java: error_prone_annotations alone does not render Error Prone" {
  printf '<project><dependencies><dependency><groupId>com.google.errorprone</groupId><artifactId>error_prone_annotations</artifactId><version>2.23.0</version></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Maven"* || "$BAR_OUTPUT" == *"Java"* ]] || false
  [[ "$BAR_OUTPUT" != *"Error Prone"* ]] || false
}

@test "java: renders Error Prone from -Xplugin:ErrorProne compiler arg" {
  printf '<project><build><plugins><plugin><artifactId>maven-compiler-plugin</artifactId><configuration><compilerArgs><arg>-Xplugin:ErrorProne</arg></compilerArgs></configuration></plugin></plugins></build></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Error Prone"* ]] || false
}

@test "java: a versionless managed dependency does not take the next dependency's version" {
  printf '<project><dependencies><dependency><groupId>org.projectlombok</groupId><artifactId>lombok</artifactId></dependency><dependency><groupId>com.google.guava</groupId><version>33.0.0</version><artifactId>guava</artifactId></dependency></dependencies></project>\n' > "$FAKE_PROJ/pom.xml"
  bar_run java "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Lombok"* ]] || false
  [[ "$BAR_OUTPUT" != *"33.0.0"* ]] || false
}
