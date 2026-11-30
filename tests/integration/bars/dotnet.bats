#!/usr/bin/env bats
# Integration tests for the dotnet bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "dotnet: exits silently when no .NET files" {
  bar_run dotnet "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "dotnet: renders .NET from global.json" {
  printf '{"sdk":{"version":"8.0.100"}}\n' > "$FAKE_PROJ/global.json"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *".NET"* ]] || false
  [[ "$BAR_OUTPUT" == *"8.0.100"* ]] || false
}

@test "dotnet: renders .NET from Directory.Build.props" {
  printf '<Project></Project>\n' > "$FAKE_PROJ/Directory.Build.props"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *".NET"* ]] || false
}

@test "dotnet: renders target framework from .csproj" {
  printf '{"sdk":{"version":"8.0.100"}}\n' > "$FAKE_PROJ/global.json"
  cat > "$FAKE_PROJ/MyApp.csproj" <<'EOF'
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFramework>net8.0</TargetFramework>
  </PropertyGroup>
</Project>
EOF
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"net8.0"* ]] || false
}

@test "dotnet: renders .NET from .csproj without global.json" {
  cat > "$FAKE_PROJ/MyApp.csproj" <<'EOF'
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFramework>net8.0</TargetFramework>
  </PropertyGroup>
</Project>
EOF
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *".NET"* ]] || false
  [[ "$BAR_OUTPUT" == *"net8.0"* ]] || false
}

@test "dotnet: renders .NET from .sln file" {
  printf 'Microsoft Visual Studio Solution File, Format Version 12.00\n' \
    > "$FAKE_PROJ/MySolution.sln"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *".NET"* ]] || false
}

@test "dotnet: renders ASP.NET Core when in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk.Web"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.AspNetCore.App"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ASP.NET"* ]] || false
}

@test "dotnet: renders xUnit when in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="xunit" Version="2.6.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"xUnit"* ]] || false
}

@test "dotnet: renders NUnit when in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="NUnit" Version="4.0.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"NUnit"* ]] || false
}

@test "dotnet: renders EF Core when in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.EntityFrameworkCore" Version="8.0.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"EF"* ]] || false
}

@test "dotnet: renders StyleCop when in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="StyleCop.Analyzers" Version="1.2.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"StyleCop"* ]] || false
}

# ── Slot 4: Add-ons ──────────────────────────────────────────────────────────

@test "dotnet: renders gRPC when Grpc.AspNetCore in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Grpc.AspNetCore" Version="2.62.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"gRPC"* ]] || false
}

@test "dotnet: renders SignalR when Microsoft.AspNetCore.SignalR in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.AspNetCore.SignalR" Version="1.1.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SignalR"* ]] || false
}

@test "dotnet: renders SignalR when Microsoft.AspNetCore.SignalR.Client in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.AspNetCore.SignalR.Client" Version="8.0.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SignalR"* ]] || false
}

@test "dotnet: no SignalR when only ASP.NET Core without explicit SignalR package" {
  printf '<Project Sdk="Microsoft.NET.Sdk.Web"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.AspNetCore.App"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"SignalR"* ]] || false
}

@test "dotnet: add-ons appear between framework and testing" {
  printf '<Project Sdk="Microsoft.NET.Sdk.Web"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.AspNetCore.App"/><PackageReference Include="Grpc.AspNetCore" Version="2.62.0"/><PackageReference Include="xunit" Version="2.6.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  local grpc_pos xunit_pos asp_pos
  grpc_pos=${BAR_OUTPUT%%gRPC*}
  xunit_pos=${BAR_OUTPUT%%xUnit*}
  asp_pos=${BAR_OUTPUT%%ASP.NET*}
  [[ ${#asp_pos} -lt ${#grpc_pos} ]] || false
  [[ ${#grpc_pos} -lt ${#xunit_pos} ]] || false
}

# ── Slot 6: Tooling additions ────────────────────────────────────────────────

@test "dotnet: renders Dapper when in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Dapper" Version="2.1.35"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Dapper"* ]] || false
}

@test "dotnet: Dapper appears after EF Core" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.EntityFrameworkCore" Version="8.0.0"/><PackageReference Include="Dapper" Version="2.1.35"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  local ef_pos dapper_pos
  ef_pos=${BAR_OUTPUT%%EF*}
  dapper_pos=${BAR_OUTPUT%%Dapper*}
  [[ ${#ef_pos} -lt ${#dapper_pos} ]] || false
}

@test "dotnet: renders FluentValidation when in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="FluentValidation" Version="11.9.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"FluentValidation"* ]] || false
}

@test "dotnet: renders FluentValidation when FluentValidation.AspNetCore in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="FluentValidation.AspNetCore" Version="11.3.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"FluentValidation"* ]] || false
}

@test "dotnet: renders MediatR when in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="MediatR" Version="12.2.0"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"MediatR"* ]] || false
}

@test "dotnet: renders Serilog when in csproj" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Serilog" Version="3.1.1"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Serilog"* ]] || false
}

@test "dotnet: full slot 6 ordering: StyleCop → FluentValidation → MediatR → EF Core → Dapper → Serilog" {
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="StyleCop.Analyzers" Version="1.2.0"/><PackageReference Include="Microsoft.EntityFrameworkCore" Version="8.0.0"/><PackageReference Include="Dapper" Version="2.1.35"/><PackageReference Include="FluentValidation" Version="11.9.0"/><PackageReference Include="MediatR" Version="12.2.0"/><PackageReference Include="Serilog" Version="3.1.1"/></ItemGroup></Project>\n' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  local sc fv mediatr ef dapper serilog
  sc=${BAR_OUTPUT%%StyleCop*}
  fv=${BAR_OUTPUT%%FluentValidation*}
  mediatr=${BAR_OUTPUT%%MediatR*}
  ef=${BAR_OUTPUT%%EF*}
  dapper=${BAR_OUTPUT%%Dapper*}
  serilog=${BAR_OUTPUT%%Serilog*}
  [[ ${#sc} -lt ${#fv} ]] || false
  [[ ${#fv} -lt ${#mediatr} ]] || false
  [[ ${#mediatr} -lt ${#ef} ]] || false
  [[ ${#ef} -lt ${#dapper} ]] || false
  [[ ${#dapper} -lt ${#serilog} ]] || false
}

# ── Slot 1: Language (C# / F#) ───────────────────────────────────────────────

@test "dotnet: renders .NET from .fsproj alone" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup></ItemGroup></Project>' > "$FAKE_PROJ/App.fsproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *".NET"* ]] || false
  [[ "$BAR_OUTPUT" == *"net8.0"* ]] || false
}

@test "dotnet: renders F# for an .fsproj" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup></ItemGroup></Project>' > "$FAKE_PROJ/App.fsproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"F#"* ]] || false
  [[ "$BAR_OUTPUT" != *"C#"* ]] || false
}

@test "dotnet: renders C# for a .csproj" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup></ItemGroup></Project>' > "$FAKE_PROJ/App.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"C#"* ]] || false
  [[ "$BAR_OUTPUT" != *"F#"* ]] || false
}

@test "dotnet: renders LangVersion on the language segment" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework><LangVersion>12</LangVersion></PropertyGroup><ItemGroup></ItemGroup></Project>' > "$FAKE_PROJ/App.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"C# 12"* ]] || false
}

@test "dotnet: reads packages from an .fsproj" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="xunit" Version="2.6.0"/></ItemGroup></Project>' > "$FAKE_PROJ/App.fsproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"xUnit"* ]] || false
}

@test "dotnet: language comes before the framework" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.AspNetCore.App"/></ItemGroup></Project>' > "$FAKE_PROJ/App.csproj"
  bar_run dotnet "$FAKE_PROJ"
  local lang fw
  lang=${BAR_OUTPUT%%C#*}
  fw=${BAR_OUTPUT%%ASP.NET*}
  [[ ${#lang} -lt ${#fw} ]] || false
}

# ── Slot 3: Frameworks ───────────────────────────────────────────────────────

@test "dotnet: renders .NET Aspire from Aspire.Hosting" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Aspire.Hosting.AppHost" Version="9.0.0"/></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *".NET Aspire"* ]] || false
  [[ "$BAR_OUTPUT" == *"9.0.0"* ]] || false
}

@test "dotnet: renders .NET Aspire from IsAspireHost" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework><IsAspireHost>true</IsAspireHost></PropertyGroup><ItemGroup></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *".NET Aspire"* ]] || false
}

@test "dotnet: no .NET Aspire when IsAspireHost is false" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework><IsAspireHost>false</IsAspireHost></PropertyGroup><ItemGroup></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"C#"* ]] || false
  [[ "$BAR_OUTPUT" != *"Aspire"* ]] || false
}

@test "dotnet: renders Avalonia when in csproj" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Avalonia" Version="11.1.0"/></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Avalonia"* ]] || false
  [[ "$BAR_OUTPUT" == *"11.1.0"* ]] || false
}

@test "dotnet: renders WPF when UseWPF is true" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework><UseWPF>true</UseWPF></PropertyGroup><ItemGroup></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"WPF"* ]] || false
}

@test "dotnet: no WPF when UseWPF is false" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework><UseWPF>false</UseWPF></PropertyGroup><ItemGroup></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"C#"* ]] || false
  [[ "$BAR_OUTPUT" != *"WPF"* ]] || false
}

@test "dotnet: renders WinForms when UseWindowsForms is true" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework><UseWindowsForms>true</UseWindowsForms></PropertyGroup><ItemGroup></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"WinForms"* ]] || false
}

@test "dotnet: renders Orleans when Microsoft.Orleans in csproj" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.Orleans.Server" Version="8.2.0"/></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Orleans"* ]] || false
}

@test "dotnet: slot-3 frameworks appear before slot-4 add-ons and slot-5 testing" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.Orleans.Server" Version="8.2.0"/><PackageReference Include="Grpc.AspNetCore" Version="2.62.0"/><PackageReference Include="xunit" Version="2.6.0"/></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  local orleans grpc xunit
  orleans=${BAR_OUTPUT%%Orleans*}
  grpc=${BAR_OUTPUT%%gRPC*}
  xunit=${BAR_OUTPUT%%xUnit*}
  [[ ${#orleans} -lt ${#grpc} ]] || false
  [[ ${#grpc} -lt ${#xunit} ]] || false
}

# ── Slot 5: Testing libraries ────────────────────────────────────────────────

@test "dotnet: renders FluentAssertions when in csproj" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="FluentAssertions" Version="6.12.0"/></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"FluentAssertions"* ]] || false
}

@test "dotnet: renders Moq when in csproj" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Moq" Version="4.20.0"/></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Moq"* ]] || false
}

@test "dotnet: renders NSubstitute when in csproj" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="NSubstitute" Version="5.1.0"/></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"NSubstitute"* ]] || false
}

@test "dotnet: renders bUnit when in csproj" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="bunit" Version="1.28.9"/></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"bUnit"* ]] || false
}

@test "dotnet: renders Testcontainers when a Testcontainers module is in csproj" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="Testcontainers.PostgreSql" Version="3.9.0"/></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Testcontainers"* ]] || false
}

@test "dotnet: testing libraries appear after the runner and before slot-6 tooling" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup><ItemGroup><PackageReference Include="xunit" Version="2.6.0"/><PackageReference Include="Moq" Version="4.20.0"/><PackageReference Include="StyleCop.Analyzers" Version="1.2.0"/></ItemGroup></Project>' > "$FAKE_PROJ/x.csproj"
  bar_run dotnet "$FAKE_PROJ"
  local xunit moq sc
  xunit=${BAR_OUTPUT%%xUnit*}
  moq=${BAR_OUTPUT%%Moq*}
  sc=${BAR_OUTPUT%%StyleCop*}
  [[ ${#xunit} -lt ${#moq} ]] || false
  [[ ${#moq} -lt ${#sc} ]] || false
}

# ── Cache fingerprint covers the project files ───────────────────────────────

@test "dotnet: cache invalidates when the .csproj changes within TTL" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup></Project>' > "$FAKE_PROJ/App.csproj"
  touch -t 202001010000 "$FAKE_PROJ/App.csproj"
  bar_run dotnet "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"net8.0"* ]] || false
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net9.0</TargetFramework></PropertyGroup></Project>' > "$FAKE_PROJ/App.csproj"
  bar_run dotnet "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"net9.0"* ]] || false
}

@test "dotnet: cache invalidates when the .fsproj changes within TTL" {
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup></Project>' > "$FAKE_PROJ/App.fsproj"
  touch -t 202001010000 "$FAKE_PROJ/App.fsproj"
  bar_run dotnet "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"net8.0"* ]] || false
  printf '%s\n' '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net9.0</TargetFramework></PropertyGroup></Project>' > "$FAKE_PROJ/App.fsproj"
  bar_run dotnet "$FAKE_PROJ" 60
  [[ "$BAR_OUTPUT" == *"net9.0"* ]] || false
}
