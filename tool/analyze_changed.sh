#!/usr/bin/env bash
# Enforces the strict lint rules and source conventions on edited files only, so legacy files are not
# touched until someone edits them. Errors and warnings fail everywhere; info-level lints and the
# regex conventions below fail only in files changed since the given point.
#
# Usage: tool/analyze_changed.sh --staged      files staged for commit
#        tool/analyze_changed.sh --base <ref>  files changed since <ref> (merge base)
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

packages=(packages/domain packages/ocr app)
then_chain='\.then\('
ui_boundary="^import 'package:spendwise/(ledger|settings)/"
ui_allowed="package:spendwise/ledger/analysis/|package:spendwise/settings/display_preferences\.dart'"

case "${1:-}" in
  --staged)
    # In a merge, files that match the merged-in side were edited elsewhere and are not checked here.
    if git rev-parse -q --verify MERGE_HEAD >/dev/null; then
      changed="$(git diff --cached --name-only --diff-filter=ACMR MERGE_HEAD)"
    else
      changed="$(git diff --cached --name-only --diff-filter=ACMR)"
    fi
    ;;
  --base) changed="$(git diff --name-only --diff-filter=ACMR "${2:?--base needs a ref}...HEAD")" ;;
  *) echo "usage: $0 --staged | --base <ref>" >&2; exit 2 ;;
esac

changed_dart="$(printf '%s\n' "$changed" | grep -E '\.dart$' | grep -Ev '\.g\.dart$' || true)"
changed_list="$(mktemp)"
trap 'rm -f "$changed_list"' EXIT
printf '%s\n' "$changed_dart" | sed "s|^|$repo_root/|" > "$changed_list"

failed=0

for package in "${packages[@]}"; do
  echo "analyze: $package"
  if output="$(cd "$package" && dart analyze --format=machine 2>&1)"; then
    analyze_status=0
  else
    analyze_status=$?
  fi
  # dart analyze exits 1 to 3 when it reports diagnostics; any other status means it did not run.
  if [[ "$analyze_status" -gt 3 ]]; then
    echo "dart analyze failed to run in $package (exit $analyze_status):" >&2
    printf '%s\n' "$output" >&2
    failed=1
    continue
  fi
  violations="$(printf '%s\n' "$output" | awk -F'|' -v list="$changed_list" '
    BEGIN { while ((getline line < list) > 0) changed[line] = 1 }
    NF >= 8 && ($1 != "INFO" || ($4 in changed)) { print $4 ":" $5 ": " $3 " - " $8 }
  ')"
  if [[ -n "$violations" ]]; then
    printf '%s\n' "$violations" >&2
    failed=1
  fi
done

lib_files="$(printf '%s\n' "$changed_dart" | grep -E '(^|/)lib/' || true)"
if [[ -n "$lib_files" ]]; then
  then_hits="$(printf '%s\n' "$lib_files" | xargs grep -nE "$then_chain" 2>/dev/null || true)"
  if [[ -n "$then_hits" ]]; then
    echo "Use async/await, not .then(), in edited files:" >&2
    printf '%s\n' "$then_hits" >&2
    failed=1
  fi

  ui_files="$(printf '%s\n' "$lib_files" | grep -E '^app/lib/ui/' || true)"
  if [[ -n "$ui_files" ]]; then
    ui_hits="$(printf '%s\n' "$ui_files" | xargs grep -nE "$ui_boundary" 2>/dev/null | grep -vE "$ui_allowed" || true)"
    if [[ -n "$ui_hits" ]]; then
      echo "app/lib/ui must not import from ledger/ or settings/ (except ledger/analysis result types and settings/display_preferences.dart) in edited files:" >&2
      printf '%s\n' "$ui_hits" >&2
      failed=1
    fi
  fi
fi

if [[ "$failed" -ne 0 ]]; then
  echo "analyze_changed: fix every violation in the files you edited." >&2
  exit 1
fi
echo "analyze_changed: edited files follow the rules"
