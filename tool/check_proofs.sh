#!/usr/bin/env bash
# Builds the Lean proofs in proofs/, audits the axioms they rest on, replays them through Lean's
# kernel and checks that the Dart cases generated from the model are up to date. The audit and the
# replay first have to reject the known violations in proofs/Canary.lean and
# proofs/CanaryUnchecked.lean, which shows that they work on this run.
#
# Usage: tool/check_proofs.sh           fail when the committed cases differ from the model
#        tool/check_proofs.sh --update  write the cases
set -euo pipefail

# shellcheck source=tool/git_environment.sh
source "$(git rev-parse --show-toplevel)/tool/git_environment.sh"

usage() {
  echo "usage: $0 [--update]" >&2
  exit 2
}

fail() {
  echo "check_proofs: $1" >&2
  exit 1
}

update=0
case "$#:${1-}" in
  0:) ;;
  1:--update) update=1 ;;
  *) usage ;;
esac

command -v lake > /dev/null ||
  fail "lake was not found on PATH; proofs/README.md describes how to install Lean"

generated="$(mktemp -d "${TMPDIR:-/tmp}/proof_cases.XXXXXX")"
trap 'rm -rf "$generated"' EXIT

cd proofs
lake build

canary_build="$(lake build Canary CanaryUnchecked 2>&1)" || {
  echo "$canary_build"
  fail "the canaries did not build"
}

canary_status=0
canary_report="$(lake env lean --run Audit.lean Canary 2>&1)" || canary_status=$?
for name in usesSorry usesCustomAxiom usesNativeDecide; do
  grep -q "^disallowed axiom: Canary\.$name uses " <<< "$canary_report" || {
    echo "$canary_report"
    fail "the audit did not reject Canary.$name"
  }
done
[[ "$canary_status" -eq 1 ]] || fail "the audit accepted the canary"

unchecked_report="$(lake env leanchecker CanaryUnchecked 2>&1)" &&
  fail "the kernel replay accepted CanaryUnchecked"
grep -q "CanaryUnchecked\.skipsKernel" <<< "$unchecked_report" || {
  echo "$unchecked_report"
  fail "the kernel replay did not reject CanaryUnchecked.skipsKernel"
}

lake env lean --run Audit.lean
modules="$(find SpendWise -name '*.lean' | sed 's/\.lean$//; s|/|.|g')"
# shellcheck disable=SC2086
lake env leanchecker $modules
lake env lean --run GenerateCases.lean "$generated"
cd ..

case_files="$(cd "$generated" && find packages -type f)"

if [[ "$update" -eq 1 ]]; then
  cp -R "$generated/packages" .
  echo "check_proofs: proofs, axiom audit and kernel replay passed, cases written to" "$case_files"
  exit 0
fi

stale=0
while IFS= read -r file; do
  diff -uN "$file" "$generated/$file" || stale=1
done <<< "$case_files"
[[ "$stale" -eq 0 ]] ||
  fail "the committed cases differ from the model; run tool/check_proofs.sh --update"
echo "check_proofs: proofs, axiom audit, kernel replay and generated cases passed"
