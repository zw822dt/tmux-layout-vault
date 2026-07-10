#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
export LAYOUTS_FILE="$ROOT_DIR/config/layouts.toml"
# shellcheck source=../lib/layouts.sh
source "$ROOT_DIR/lib/layouts.sh"

failures=0
check() {
  local name="$1"
  shift
  if "$@"; then
    printf 'ok %s\n' "$name"
  else
    printf 'not ok %s\n' "$name"
    failures=$((failures + 1))
  fi
}

assert_eq() {
  local expected="$1" actual="$2" label="$3"
  if [[ "$expected" == "$actual" ]]; then
    return 0
  fi
  printf 'assert_eq failed: %s\nexpected: %s\nactual:   %s\n' "$label" "$expected" "$actual" >&2
  return 1
}

test_toml_parses() {
  python3 - <<'PY'
import tomllib
from pathlib import Path
path = Path("config/layouts.toml")
with path.open("rb") as handle:
    data = tomllib.load(handle)
assert data["version"] == 1
assert "logs" in data["layouts"]
assert "incident" in data["layouts"]
PY
}

test_layout_list() {
  local out
  out="$(list_layouts "$LAYOUTS_FILE")"
  [[ "$out" == *"logs"* && "$out" == *"archive"* ]]
}

test_default() {
  assert_eq "logs" "$(layout_default "$LAYOUTS_FILE")" "default layout"
}

test_pane_count() {
  assert_eq "3" "$(layout_pane_count logs "$LAYOUTS_FILE")" "logs pane count"
}

test_missing_layout() {
  if validate_layout missing "$LAYOUTS_FILE" 2>/dev/null; then
    return 1
  fi
}

test_dry_run() {
  local out
  out="$(bin/tmux-up -n logs)"
  [[ "$out" == *"new-session"* && "$out" == *"split-window"* ]]
}

test_shell_syntax() {
  bash -n bin/tmux-up
  bash -n lib/layouts.sh
  bash -n tests/run.sh
}

check "toml parses" test_toml_parses
check "layout list" test_layout_list
check "default layout" test_default
check "pane count" test_pane_count
check "missing layout fails" test_missing_layout
check "dry run output" test_dry_run
check "shell syntax" test_shell_syntax

if [[ "$failures" -ne 0 ]]; then
  printf '%s test(s) failed\n' "$failures" >&2
  exit 1
fi
printf 'all tests passed\n'
