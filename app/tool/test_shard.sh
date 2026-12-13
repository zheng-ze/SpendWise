#!/usr/bin/env bash
# Runs one shard of the app tests with coverage. Widget tests (the slow ones) and logic tests are
# sharded separately so every shard mixes files of one cost, and the two kinds run concurrently.
#
#   app/tool/test_shard.sh <widget|logic> <index from 0> <total shards of that kind>
set -euo pipefail

kind="${1:?kind: widget or logic}"
index="${2:?shard index}"
total="${3:?total shards}"

cd "$(dirname "$0")/.."

widget_files="$(grep -rl testWidgets test --include='*_test.dart' | sort)"
all_files="$(find test -name '*_test.dart' | sort)"

case "$kind" in
  widget) kind_files="$widget_files" ;;
  logic) kind_files="$(comm -23 <(echo "$all_files") <(echo "$widget_files"))" ;;
  *) echo "unknown kind: $kind" >&2; exit 2 ;;
esac

shard_files="$(echo "$kind_files" | awk -v i="$index" -v n="$total" '(NR - 1) % n == i')"
if [ -z "$shard_files" ]; then
  echo "no $kind test files in shard $index of $total" >&2
  exit 1
fi

# Without file arguments flutter test would run everything, so the list is passed explicitly.
# shellcheck disable=SC2086
flutter test --no-pub --coverage $shard_files
