#!/usr/bin/env bash
# Enforces the lint rules and the banned-pattern conventions. Every analyzer finding, info level
# included, fails in every package. A canary package with a known violation proves that the analyzer
# plugin runs, because the analyzer reports no issues when the plugin fails to load. The regex rules
# in tool/conventions.dart fail only in the files edited; --all checks every file.
#
# Usage: tool/analyze_changed.sh --staged      files staged for commit
#        tool/analyze_changed.sh --base <ref>  files changed since <ref> (merge base)
#        tool/analyze_changed.sh --all         every file in every package
# Every package is analyzed unless --packages "<path> <path>" names some of them. The plugin canary
# and the conventions run happen either way.
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"
# Flutter runs its own git commands, which must not see this repository's git variables. The index
# is kept for the conventions run: `git commit -a` and `git commit <path>` pass a temporary one.
index_file="${GIT_INDEX_FILE:-}"
[[ -z "$index_file" || "$index_file" == /* ]] || index_file="$repo_root/$index_file"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

source tool/packages.sh

usage() {
  echo "usage: $0 (--staged | --base <ref> | --all) [--packages \"<paths>\"]" >&2
  exit 2
}

known_package() {
  local package
  for package in "${packages[@]}"; do
    [[ "$package" != "$1" ]] || return 0
  done
  return 1
}

mode=()
selected=("${packages[@]}")
while [[ $# -gt 0 ]]; do
  case "$1" in
    --staged|--all) [[ ${#mode[@]} -eq 0 ]] || usage; mode=("$1"); shift ;;
    --base) [[ ${#mode[@]} -eq 0 ]] || usage; mode=(--base "${2:?--base needs a ref}"); shift 2 ;;
    --packages) read -r -a selected <<< "${2:?--packages needs a list}"; shift 2 ;;
    *) usage ;;
  esac
done
[[ ${#mode[@]} -gt 0 && ${#selected[@]} -gt 0 ]] || usage

for package in "${selected[@]}"; do
  known_package "$package" && continue
  echo "analyze_changed: unknown package '$package'; tool/packages.txt lists them" >&2
  exit 2
done

failed=0

plugin_path="$repo_root/packages/spendwise_lints"
canary_rule=seam_7
# The analysis server compiles one copy of the plugin per analyzed directory and keeps it, so the
# canary keeps one path per checkout: a new mktemp directory each run would compile and keep another.
checkout_id="$(printf '%s' "$repo_root" | cksum | cut -d ' ' -f 1)"
canary_dir="${TMPDIR:-/tmp}/spendwise_canary_$checkout_id"

write_canary() {
  mkdir -p "$canary_dir/lib"
  printf 'name: canary\nenvironment:\n  sdk: ^3.12.0\n' >"$canary_dir/pubspec.yaml"
  printf "plugins:\n  spendwise_lints:\n    path: '%s'\n" "$plugin_path" \
    >"$canary_dir/analysis_options.yaml"
  printf 'String canary(String id) => id.toLowerCase();\n' >"$canary_dir/lib/canary.dart"
}

check_plugin_runs() {
  local output
  echo "analyze: plugin canary"
  write_canary
  output="$(cd "$canary_dir" && dart analyze --fatal-infos --fatal-warnings 2>&1)" || true
  [[ "$output" != *"$canary_rule"* ]] || return 0
  printf '%s\n' "$output" >&2
  echo "analyze_changed: the spendwise_lints analyzer plugin did not run: the canary did not report" >&2
  echo "$canary_rule, so every plugin rule is off. Check that $plugin_path resolves and compiles." >&2
  failed=1
}

analyze_package() {
  local package="$1"
  echo "analyze: $package"
  (cd "$package" && dart analyze --fatal-infos --fatal-warnings) || failed=1
}

check_plugin_runs

for package in "${selected[@]}"; do
  analyze_package "$package"
done

env ${index_file:+"GIT_INDEX_FILE=$index_file"} dart tool/conventions.dart "${mode[@]}" || failed=1

if [[ "$failed" -ne 0 ]]; then
  echo "analyze_changed: fix every violation reported above." >&2
  echo "Banned patterns and their alternatives are listed in docs/BANNED.md." >&2
  exit 1
fi
echo "analyze_changed: checks passed"
