#!/usr/bin/env bash
# Runs the tests that CI would select for a change. The selection is tool/ci_plan.dart's; this script
# and tool/test_changed.dart only run it.
#
# Usage: tool/test_changed.sh --staged      files staged for commit
#        tool/test_changed.sh --base <ref>  files changed since <ref> (merge base)
#        tool/test_changed.sh --all         every test
# The tests run against the working tree, unstaged edits included.
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"
# Flutter runs its own git commands, which must not see this repository's git variables.
index_file="${GIT_INDEX_FILE:-}"
[[ -z "$index_file" || "$index_file" == /* ]] || index_file="$repo_root/$index_file"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

exec env ${index_file:+"GIT_INDEX_FILE=$index_file"} dart tool/test_changed.dart "$@"
