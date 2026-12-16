#!/usr/bin/env bash
# Enforces the strict lint rules and the banned-pattern conventions. Errors and warnings fail
# everywhere, so a broken unedited file is caught. Info-level lints, plugin rules and the regex rules
# in tool/conventions.dart fail only in the files edited, so legacy files are not touched until
# someone edits them. --all checks every file, for tickets that fix a whole group of violations.
#
# Usage: tool/analyze_changed.sh --staged      files staged for commit
#        tool/analyze_changed.sh --base <ref>  files changed since <ref> (merge base)
#        tool/analyze_changed.sh --all         every file in every package
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

packages=(packages/domain packages/analysis packages/test_support packages/ocr packages/spendwise_lints app)

case "${1:-}" in
  --staged|--all) mode=("$1") ;;
  --base) mode=(--base "${2:?--base needs a ref}") ;;
  *) echo "usage: $0 --staged | --base <ref> | --all" >&2; exit 2 ;;
esac

failed=0

# Run in $package: a whole-package analyze fails on errors and warnings, since a change can break an
# unedited caller.
analyze_package() {
  local package="$1"
  echo "analyze: $package"
  local output
  if ! output="$(cd "$package" && dart analyze 2>&1)"; then
    printf '%s\n' "$output" | grep -E '^\s+(error|warning) |^An error occurred' >&2 || printf '%s\n' "$output" >&2
    failed=1
  fi
}

# Run in $package: edited files fail on any diagnostic, info level and plugin rules included.
analyze_files() {
  local package="$1"
  shift
  echo "analyze (strict): $package, $# files"
  if ! (cd "$package" && dart analyze --fatal-infos "$@"); then
    failed=1
  fi
}

if [[ "${mode[0]}" == "--all" ]]; then
  for package in "${packages[@]}"; do
    echo "analyze (strict): $package"
    if ! (cd "$package" && dart analyze --fatal-infos); then
      failed=1
    fi
  done
  if ! dart tool/conventions.dart --all; then
    failed=1
  fi
else
  edited=()
  while IFS= read -r file; do
    [[ -n "$file" ]] && edited+=("$file")
  done < <(dart tool/conventions.dart "${mode[@]}" --print-files)

  for package in "${packages[@]}"; do
    analyze_package "$package"
    in_package=()
    for file in ${edited[@]+"${edited[@]}"}; do
      [[ "$file" == "$package/"* ]] && in_package+=("${file#"$package"/}")
    done
    if [[ ${#in_package[@]} -gt 0 ]]; then
      analyze_files "$package" "${in_package[@]}"
    fi
  done

  if [[ ${#edited[@]} -gt 0 ]]; then
    if ! dart tool/conventions.dart "${edited[@]}"; then
      failed=1
    fi
  fi
fi

if [[ "$failed" -ne 0 ]]; then
  echo "analyze_changed: fix every violation in the files you edited." >&2
  exit 1
fi
echo "analyze_changed: checks passed"
