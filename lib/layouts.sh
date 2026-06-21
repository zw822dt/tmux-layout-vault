#!/usr/bin/env bash
# shellcheck shell=bash
# Layout catalog helpers for bin/tmux-up.

set -o pipefail

LAYOUTS_FILE="${LAYOUTS_FILE:-config/layouts.toml}"

layout_die() {
  printf 'tmux-up: %s\n' "$*" >&2
  return 1
}

trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

toml_get() {
  local section="$1"
  local key="$2"
  local file="${3:-$LAYOUTS_FILE}"
  local line current="" value="" want_section="$section"
  if [[ "$section" == "root" ]]; then
    want_section=""
  fi
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    if [[ "$line" =~ ^\[([A-Za-z0-9_.-]+)\]$ ]]; then
      current="${BASH_REMATCH[1]}"
      continue
    fi
    if [[ "$current" == "$want_section" && "$line" == "$key = "* ]]; then
      value="${line#*=}"
      value="$(trim "$value")"
      if [[ "$value" == "'"*"'" ]]; then
        value="${value:1:${#value}-2}"
      fi
      printf '%s' "$value"
      return 0
    fi
  done < "$file"
  return 1
}

layout_exists() {
  local layout="$1"
  local file="${2:-$LAYOUTS_FILE}"
  grep -q "^\[layouts\.${layout}\]$" "$file" 2>/dev/null
}

layout_default() {
  local file="${1:-$LAYOUTS_FILE}" value
  value="$(toml_get root default_layout "$file" 2>/dev/null || true)"
  if [[ -z "$value" ]]; then
    value="logs"
  fi
  printf '%s' "$value"
}

layout_description() {
  local layout="$1"
  local file="${2:-$LAYOUTS_FILE}"
  toml_get "layouts.${layout}" "description" "$file"
}

list_layouts() {
  local file="${1:-$LAYOUTS_FILE}"
  local line layout
  while IFS= read -r line; do
    if [[ "$line" =~ ^\[layouts\.([A-Za-z0-9_-]+)\]$ ]]; then
      layout="${BASH_REMATCH[1]}"
      printf '%s\t%s\n' "$layout" "$(layout_description "$layout" "$file")"
    fi
  done < "$file"
}

layout_pane_count() {
  local layout="$1"
  local file="${2:-$LAYOUTS_FILE}"
  local index=1 name cmd
  while :; do
    name="$(toml_get "layouts.${layout}" "name${index}" "$file" 2>/dev/null || true)"
    cmd="$(toml_get "layouts.${layout}" "cmd${index}" "$file" 2>/dev/null || true)"
    if [[ -z "$name" && -z "$cmd" ]]; then
      break
    fi
    if [[ -z "$name" || -z "$cmd" ]]; then
      layout_die "layout ${layout} has an incomplete pane ${index}"
      return 1
    fi
    index=$((index + 1))
  done
  printf '%s' "$((index - 1))"
}

layout_pane_name() {
  local layout="$1" index="$2" file="${3:-$LAYOUTS_FILE}"
  toml_get "layouts.${layout}" "name${index}" "$file"
}

layout_pane_cmd() {
  local layout="$1" index="$2" file="${3:-$LAYOUTS_FILE}"
  toml_get "layouts.${layout}" "cmd${index}" "$file"
}

validate_layout() {
  local layout="$1"
  local file="${2:-$LAYOUTS_FILE}"
  local count index name cmd
  if ! layout_exists "$layout" "$file"; then
    layout_die "unknown layout: ${layout}"
    return 1
  fi
  if [[ -z "$(layout_description "$layout" "$file")" ]]; then
    layout_die "layout ${layout} is missing description"
    return 1
  fi
  count="$(layout_pane_count "$layout" "$file")" || return 1
  if [[ "$count" -lt 1 ]]; then
    layout_die "layout ${layout} has no panes"
    return 1
  fi
  index=1
  while [[ "$index" -le "$count" ]]; do
    name="$(layout_pane_name "$layout" "$index" "$file")"
    cmd="$(layout_pane_cmd "$layout" "$index" "$file")"
    if [[ -z "$name" || -z "$cmd" ]]; then
      layout_die "layout ${layout} pane ${index} is incomplete"
      return 1
    fi
    index=$((index + 1))
  done
  return 0
}
