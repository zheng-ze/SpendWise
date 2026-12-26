#!/usr/bin/env bash
# Fails a workflow's summary job unless every job it needs passed, or was skipped because the
# 'changes' job set the output named after that job to 'false'. Reads NEEDS, the toJSON(needs) value.
set -euo pipefail

program='
  if length != 1 or (.[0] | type) != "object" then
    error("NEEDS must be exactly one JSON object")
  else .[0] end
  | if has("changes") then . else .changes = {result: "missing"} end
  | .changes.outputs as $asked
  | to_entries[]
  | .key as $job
  | .value.result as $result
  | ($result == "success"
      or ($job != "changes" and $result == "skipped" and $asked[$job] == "false")) as $passed
  | "\($job): \($result)",
    if $passed then empty else "::error::\($job) ended with \($result)" end
'

report="$(printf '%s' "${NEEDS:-}" | jq -rs "$program")"
printf '%s\n' "$report"
[[ $report != *::error::* ]]
