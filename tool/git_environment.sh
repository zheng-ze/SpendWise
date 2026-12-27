# shellcheck shell=bash
# Sourced by the hook and tool scripts. Moves to the repository root and removes this repository's
# git variables, because Flutter runs its own git commands and must not see them. The index path is
# kept in `index_file`, since `git commit -a` and `git commit <path>` pass a temporary index.
repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root" || exit 1
index_file="${GIT_INDEX_FILE:-}"
[[ -z "$index_file" || "$index_file" == /* ]] || index_file="$repo_root/$index_file"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
