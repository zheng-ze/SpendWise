# SpendWise

SpendWise is a personal finance app built in Flutter.

## Project map

- `packages/domain/` contains pure Dart models, `LedgerState`, and accounting. It must not depend on
  Flutter.
- `packages/analysis/` is pure Dart analysis (queries, summaries, budget spend math) over the ledger.
  It depends on `domain` and `meta`, never on Flutter or `app/`.
- `app/` is the Flutter app and depends on `domain` and `analysis` by path.
- `proofs/` contains Lean models of pure Dart functions, their theorems and the generator of their
  test cases. See `proofs/README.md`.
- `app/lib/ui/` is layered and imports only point down: `shell` > `money` > features (every other
  folder) > `common` > `format`, `theme`, `strings`, `symbol_map.dart`. Features never import each
  other; they link through constructor callbacks (BOUND-24, BOUND-25 for tests).
- The root `pubspec.yaml` is a pub workspace over every package, with one `pubspec.lock`.
  `lint_canary/` holds one deliberate violation that proves the analyzer plugin runs.
- `docs/` contains behavior specs, architecture decisions, and working procedures.
- `docs/knowledge/` is the feature knowledge base. One entry per feature; read the relevant entry
  before planning or changing a feature. Start at `docs/knowledge/INDEX.md`.
- `CONTEXT.md` is the domain glossary and index. Read it first when working on the domain.

## Read before work

- For a feature change, open `docs/knowledge/INDEX.md`, read that feature's entry, then check its
  `Last reconciled:` marker for possible staleness.
- Read `docs/NAVIGATION.md` for the required reading order and the greenfield-design boundary.
- Work is tracked as GitHub issues on the project board "SpendWise Work Map"
  (`https://github.com/users/zheng-ze/projects/1`). Pick work only from the board's Ready column
  (Status field `Ready`; list them with `gh project item-list 1 --owner zheng-ze`), one ticket at
  a time. The assignee is the claim. Record decisions on the issue; the PR body closes it with
  `Closes #<n>`. Fill every section of `.github/pull_request_template.md`; "Review focus" lists
  only what needs human judgment.
- File every new ticket with `gh issue create` and the body sections of
  `.github/ISSUE_TEMPLATE/ticket.yml` (problem, target files and symbols, verification command,
  blast radius, severity, confidence). Status lives only in the project's Status field. Use no
  labels except the dependabot ones.
- Read `docs/DOMAIN.md` before changing `LedgerState` or its invariants.

## Domain conventions

- Mutators validate, mutate, then return `List<LedgerChange>`.
- Use `Decimal` for money.
- Normalize IDs to lowercase UUID strings at every construction boundary.
- Give int-coded enums an explicit `code`; never persist `enum.index`.
- Use half-open `[start, end)` windows.
- A domain date is UTC midnight for its named calendar day. Normalize it with `startOfDayUtc`, never
  `.toUtc()`.
- `packages/domain/` holds money-world logic only. Screen, layout, and presentation calculations
  belong in `app/`.
- Mockup data is reference only and never acceptance criteria.

## App UI code

- Name a visual value as an easy-to-find constant when it is shared, tunable or not self-explanatory:
  colors, spacing, radii, sizes and chart geometry. Inline obvious zero and identity literals (`0`,
  `1`, `EdgeInsets.zero`, `Colors.transparent`) and copy fragments used once.
- In widget code, never extract a piece as a `Widget _buildX()` method. Use a local or its own
  `StatelessWidget`.
- Every bottom sheet is an `AppSheet` that dismisses by dragging it down (phone) and by tapping
  outside it, and has no Cancel button. Header actions are only those that apply a choice, such as
  Done or Today. This deliberately differs from the approved reference frames, which draw Cancel.

## Nesting

Keep all code flat, in production code, tests, and test setup: 2 to 3 levels of nesting ideally, 5
at the absolute maximum. Depth counts widget constructors, callbacks, control flow, collection
literals, and chained call arguments. Fix it with named locals, guard clauses, and extraction; share
test setup through a helper. Full rule: `.agents/rules/code-quality.md`, "Flat methods".

## Comments

Write no comments, `///` docs or `// MARK:` dividers in Dart source. The `COMMENT-1` check fails on
any of them in an edited file. Name the intent in code, encode a constraint as a check or an API
change, and record a reason that code cannot express in the feature's entry under `docs/knowledge/`.

## Tests

- Unit test every component's reachable behavior, including each error path production can trigger.
  Money-losing or irreversible code (domain accounting, analysis spend and total math, `LedgerState` invariants, ID and date
  normalization, persistence and mappers) gets 100 percent line and branch coverage.
- Test behavior, never visuals. Write a widget test only for behavior logic tests cannot prove
  (navigation, route lifetime, a past defect). Routing logic is tested as plain unit tests.
- Whole-app coverage is advisory at 80 to 90 percent of the filtered figure from
  `app/tool/coverage_summary.dart`. Edited source files must meet the minimums under Checks.
- Full rule: `.agents/rules/testing-and-mocking.md`.

## Checks

Run `cd packages/domain && dart format . && dart test`, then `cd packages/analysis && dart format . && dart test`,
then `cd app && flutter test`, then
`tool/analyze_changed.sh --staged` (or `--base origin/main`). CI runs only the tests and packages that
`tool/ci_plan.dart` selects from the changed files. Analyzer errors, warnings and info-level
lints must be zero in every package. The shared lint set is `very_good_analysis` in the root
`analysis_options.yaml`; do not add per-package lint lists or `// ignore` comments. Source conventions
apply to every file you edit, including violations that were already there; fix them in the same
change.

`tool/test_changed.sh --staged` (or `--base <ref>`, `--all`) runs the tests CI would select.

A PR that changes a Dart function with a proof updates its Lean model in the same PR and runs
`tool/check_proofs.sh`. The table in `proofs/README.md` lists the proved functions.

Banned patterns are tracked in `docs/BANNED.md` and enforced by `tool/conventions.dart` (regex) and
`packages/spendwise_lints/` (analyzer plugin; run `dart test` there after changing a rule). A failure
names the rule id and the alternative. `tool/analyze_changed.sh --all` checks the whole tree. The
scripts and their tests live in the `tool/` package (`cd tool && dart test`). `tool/packages.txt`
lists every package once; the hook, `analyze_changed.sh` and CI read it, so add a new package there.

CI also requires coverage on every edited source file: 100 percent of lines and branches in
`packages/domain` and `packages/analysis`, 80 percent of lines in `app`. UI files, constants files and the
`lib/main.dart` entry point are excluded (`tool/coverage_exclusions.dart`). To see the
whole-app figure, run
`cd app && flutter test --coverage && dart run tool/coverage_summary.dart coverage/lcov.info`.

When the same correction comes up a second time, change the API so the mistake cannot happen; if that
is not possible, add a check. Write prose only when neither can express it. If the fix does not fit
the current change, file a ticket.
