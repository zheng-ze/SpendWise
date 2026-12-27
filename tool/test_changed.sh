#!/usr/bin/env bash
# Runs the tests that CI would select for a change. The selection is tool/ci_plan.dart's; this script
# and tool/test_changed.dart only run it.
#
# Usage: tool/test_changed.sh --staged      files staged for commit
#        tool/test_changed.sh --base <ref>  files changed since <ref> (merge base)
#        tool/test_changed.sh --all         every test
# The tests run against the working tree, unstaged edits included.
set -euo pipefail

# shellcheck source=tool/git_environment.sh
source "$(git rev-parse --show-toplevel)/tool/git_environment.sh"

exec env ${index_file:+"GIT_INDEX_FILE=$index_file"} dart tool/test_changed.dart "$@"
