#!/usr/bin/env bats
# Integration tests for the python bar script.

bats_require_minimum_version 1.5.0
load '../../helpers'

setup()    { setup_fake_proj; }
teardown() { teardown_fake_proj; }

@test "python: exits silently when no signal files present" {
  bar_run python "$FAKE_PROJ"
  stripped=$(printf '%s' "$BAR_OUTPUT" | tr -d ' \n|')
  [ -z "$stripped" ]
}

@test "python: renders Python when requirements.txt exists" {
  printf 'requests>=2.0\n' > "$FAKE_PROJ/requirements.txt"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Python"* ]] || false
}

@test "python: renders Poetry label when pyproject.toml has [tool.poetry]" {
  printf '[tool.poetry]\nname = "myapp"\nversion = "0.1.0"\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Poetry"* ]] || false
}

@test "python: renders Django when requirements.txt contains django" {
  printf 'Django>=4.2\n' > "$FAKE_PROJ/requirements.txt"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Django"* ]] || false
}

@test "python: renders Flask when requirements.txt contains flask" {
  printf 'flask>=3.0\n' > "$FAKE_PROJ/requirements.txt"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Flask"* ]] || false
}

@test "python: renders Python version from .python-version" {
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/pyproject.toml"
  printf '3.12.1\n' > "$FAKE_PROJ/.python-version"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"3.12"* ]] || false
}

@test "python: renders pytest when in pyproject.toml" {
  printf '[project]\nname = "x"\ndependencies = ["pytest"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"pytest"* ]] || false
}

@test "python: renders pytest when pytest.ini exists" {
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/pyproject.toml"
  printf '[pytest]\n' > "$FAKE_PROJ/pytest.ini"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"pytest"* ]] || false
}

@test "python: renders ruff when ruff.toml exists" {
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/pyproject.toml"
  printf 'line-length = 100\n' > "$FAKE_PROJ/ruff.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ruff"* ]] || false
}

@test "python: renders mypy when mypy.ini exists" {
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/pyproject.toml"
  printf '[mypy]\nstrict = true\n' > "$FAKE_PROJ/mypy.ini"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"mypy"* ]] || false
}

@test "python: renders Celery when in dependencies" {
  printf '[project]\nname = "x"\ndependencies = ["celery"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Celery"* ]] || false
}

@test "python: renders uv label when uv.lock exists" {
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/pyproject.toml"
  touch "$FAKE_PROJ/uv.lock"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"uv"* ]] || false
}

@test "python: renders uv label when [tool.uv] in pyproject.toml" {
  printf '[project]\nname = "x"\n[tool.uv]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"uv"* ]] || false
}

@test "python: uv takes priority over Poetry when uv.lock present" {
  printf '[tool.poetry]\nname = "myapp"\nversion = "0.1.0"\n' > "$FAKE_PROJ/pyproject.toml"
  touch "$FAKE_PROJ/uv.lock"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"uv"* ]] || false
  [[ "$BAR_OUTPUT" != *"Poetry"* ]] || false
}

@test "python: renders Pydantic when in dependencies" {
  printf '[project]\nname = "x"\ndependencies = ["pydantic"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Pydantic"* ]] || false
}

@test "python: renders HTTPX when in dependencies" {
  printf '[project]\nname = "x"\ndependencies = ["httpx"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"HTTPX"* ]] || false
}

@test "python: renders black when in dependencies" {
  printf '[project]\nname = "x"\ndependencies = ["black"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"black"* ]] || false
}

@test "python: renders black when [tool.black] in pyproject.toml" {
  printf '[project]\nname = "x"\n[tool.black]\nline-length = 100\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"black"* ]] || false
}

@test "python: renders isort when in dependencies without ruff" {
  printf '[project]\nname = "x"\ndependencies = ["isort"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"isort"* ]] || false
}

@test "python: suppresses isort when ruff is present" {
  printf '[project]\nname = "x"\ndependencies = ["isort", "ruff"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"isort"* ]] || false
  [[ "$BAR_OUTPUT" == *"ruff"* ]] || false
}

@test "python: renders Alembic when in dependencies" {
  printf '[project]\nname = "x"\ndependencies = ["alembic"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Alembic"* ]] || false
}

@test "python: renders isort when [tool.isort] in pyproject.toml without ruff" {
  printf '[project]\nname = "x"\n[tool.isort]\nprofile = "black"\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"isort"* ]] || false
}

@test "python: suppresses isort when ruff.toml present" {
  printf '[project]\nname = "x"\ndependencies = ["isort"]\n' > "$FAKE_PROJ/pyproject.toml"
  printf 'line-length = 100\n' > "$FAKE_PROJ/ruff.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" != *"isort"* ]] || false
}

@test "python: Alembic appears after SQLAlchemy when both present" {
  printf '[project]\nname = "x"\ndependencies = ["sqlalchemy", "alembic"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"SQLAlchemy"* ]] || false
  [[ "$BAR_OUTPUT" == *"Alembic"* ]] || false
  sa_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo "SQLAlchemy" | head -1 | cut -d: -f1)
  al_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo "Alembic" | head -1 | cut -d: -f1)
  [ "$al_pos" -gt "$sa_pos" ]
}

@test "python: renders Django REST Framework when djangorestframework in requirements" {
  printf 'Django>=5.0\ndjangorestframework==3.15.1\n' > "$FAKE_PROJ/requirements.txt"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Django REST Framework v3.15.1"* ]] || false
}

@test "python: renders Django Ninja when django-ninja in dependencies" {
  printf '[project]\nname = "x"\ndependencies = ["django", "django-ninja"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"Django Ninja"* ]] || false
}

@test "python: Django REST Framework appears after Django (slot 4 after slot 3)" {
  printf 'Django>=5.0\ndjangorestframework>=3.15\n' > "$FAKE_PROJ/requirements.txt"
  bar_run python "$FAKE_PROJ"
  dj_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo "Django" | head -1 | cut -d: -f1)
  drf_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo "Django REST" | head -1 | cut -d: -f1)
  [ "$drf_pos" -gt "$dj_pos" ]
}

@test "python: renders pyright when in dependencies" {
  printf '[project]\nname = "x"\ndependencies = ["pyright"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"pyright"* ]] || false
}

@test "python: renders pyright when pyrightconfig.json exists" {
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/pyproject.toml"
  printf '{}\n' > "$FAKE_PROJ/pyrightconfig.json"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"pyright"* ]] || false
}

@test "python: renders pyright when [tool.pyright] in pyproject.toml" {
  printf '[project]\nname = "x"\n[tool.pyright]\nstrict = ["src"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"pyright"* ]] || false
}

@test "python: renders basedpyright (not pyright) when [tool.basedpyright] in pyproject.toml" {
  printf '[project]\nname = "x"\n[tool.basedpyright]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"basedpyright"* ]] || false
  stripped=$(printf '%s' "$BAR_OUTPUT" | sed 's/basedpyright//g')
  [[ "$stripped" != *"pyright"* ]] || false
}

@test "python: pyright appears after mypy (static analysis order)" {
  printf '[project]\nname = "x"\ndependencies = ["pyright", "mypy"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  my_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo "mypy" | head -1 | cut -d: -f1)
  pr_pos=$(printf '%s' "$BAR_OUTPUT" | grep -bo "pyright" | head -1 | cut -d: -f1)
  [ -n "$my_pos" ]
  [ -n "$pr_pos" ]
  [ "$pr_pos" -gt "$my_pos" ]
}

@test "python: renders flake8 when in dependencies without ruff" {
  printf '[project]\nname = "x"\ndependencies = ["flake8"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"flake8"* ]] || false
}

@test "python: renders flake8 when .flake8 exists" {
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/pyproject.toml"
  printf '[flake8]\nmax-line-length = 100\n' > "$FAKE_PROJ/.flake8"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"flake8"* ]] || false
}

@test "python: renders flake8 when setup.cfg has [flake8]" {
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/pyproject.toml"
  printf '[metadata]\nname = x\n[flake8]\nmax-line-length = 100\n' > "$FAKE_PROJ/setup.cfg"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"flake8"* ]] || false
}

@test "python: renders pylint when in dependencies without ruff" {
  printf '[project]\nname = "x"\ndependencies = ["pylint"]\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"pylint"* ]] || false
}

@test "python: renders pylint when .pylintrc exists" {
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/pyproject.toml"
  printf '[MAIN]\n' > "$FAKE_PROJ/.pylintrc"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"pylint"* ]] || false
}

@test "python: renders pylint when [tool.pylint.*] in pyproject.toml" {
  printf '[project]\nname = "x"\n[tool.pylint.main]\njobs = 0\n' > "$FAKE_PROJ/pyproject.toml"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"pylint"* ]] || false
}

@test "python: suppresses flake8 and pylint when ruff is present" {
  printf '[project]\nname = "x"\ndependencies = ["flake8", "pylint", "ruff"]\n' > "$FAKE_PROJ/pyproject.toml"
  printf '[flake8]\n' > "$FAKE_PROJ/.flake8"
  printf '[MAIN]\n' > "$FAKE_PROJ/.pylintrc"
  bar_run python "$FAKE_PROJ"
  [[ "$BAR_OUTPUT" == *"ruff"* ]] || false
  [[ "$BAR_OUTPUT" != *"flake8"* ]] || false
  [[ "$BAR_OUTPUT" != *"pylint"* ]] || false
}

# ── Config files at the project root (SIGNAL_DIR subdirectory) ───────────────

@test "python: finds ruff, mypy, pyright and pytest config at the project root" {
  mkdir -p "$FAKE_PROJ/api"
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/api/pyproject.toml"
  touch "$FAKE_PROJ/ruff.toml" "$FAKE_PROJ/mypy.ini" "$FAKE_PROJ/pyrightconfig.json" "$FAKE_PROJ/pytest.ini"
  bar_run python "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/api"
  [[ "$BAR_OUTPUT" == *"ruff"* ]] || false
  [[ "$BAR_OUTPUT" == *"mypy"* ]] || false
  [[ "$BAR_OUTPUT" == *"pyright"* ]] || false
  [[ "$BAR_OUTPUT" == *"pytest"* ]] || false
}

@test "python: finds pylint and flake8 (setup.cfg) config at the project root" {
  mkdir -p "$FAKE_PROJ/api"
  printf '[project]\nname = "x"\n' > "$FAKE_PROJ/api/pyproject.toml"
  touch "$FAKE_PROJ/.pylintrc"
  printf '[flake8]\nmax-line-length = 100\n' > "$FAKE_PROJ/setup.cfg"
  bar_run python "$FAKE_PROJ" 0 '' '' "$FAKE_PROJ/api"
  [[ "$BAR_OUTPUT" == *"pylint"* ]] || false
  [[ "$BAR_OUTPUT" == *"flake8"* ]] || false
}
