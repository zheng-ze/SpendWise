#!/usr/bin/env bash
# Enforces the lint rules and the banned-pattern conventions. Every analyzer finding, info level
# included, fails in every package. One analyze run covers the packages, so the analyzer plugin is
# compiled once. lint_canary holds a known violation that the same run must report, because the
# analyzer reports no issues when the plugin fails to load. The regex rules in tool/conventions.dart
# fail only in the files edited; --all checks every file.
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
  [[ " ${packages[*]} " != *" $package "* ]] || continue
  echo "analyze_changed: unknown package '$package'; tool/packages.txt lists them" >&2
  exit 2
done

failed=0

analyze_packages() {
  local output status=0
  echo "analyze: plugin canary and ${selected[*]}"
  output="$(dart analyze --format=json --fatal-infos --fatal-warnings lint_canary "${selected[@]}")" ||
    status=$?
  printf '%s\n' "$output" | dart tool/analyze_report.dart "$status" || failed=1
}

analyze_packages

env ${index_file:+"GIT_INDEX_FILE=$index_file"} dart tool/conventions.dart "${mode[@]}" || failed=1

if [[ "$failed" -ne 0 ]]; then
  echo "analyze_changed: fix every violation reported above." >&2
  echo "Banned patterns and their alternatives are listed in docs/BANNED.md." >&2
  exit 1
fi
echo "analyze_changed: checks passed"
