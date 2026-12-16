# Banned patterns

One row per ban that tooling enforces or will enforce. `tool/conventions.dart` runs the `regex`
rules and the `packages/spendwise_lints/` analyzer plugin runs the `plugin` rules. Both check edited
files only in the PR gate (`tool/analyze_changed.sh --staged` or `--base <ref>`); `--all` checks the
whole tree. The failure message names the rule id and the alternative.

A test (`app/test/tool/banned_tracker_test.dart`) fails when an enforced rule has no row, a row has
no check, or the alternative here differs from the one the check reports. Columns are fixed; keep
each row on one line.

To add a ban, register the rule, add its fixtures, add a row, and fix every existing violation in
the same PR.

| Rule id | Banned | Alternative | Mechanism | Seam files | Ticket | Status |
| --- | --- | --- | --- | --- | --- | --- |
| domain-double | double in domain code | use Decimal | regex | none | #709 | enforced |
| domain-to-utc | .toUtc() in domain code | use startOfDayUtc for dates | regex | none | #709 | enforced |
| domain-wall-clock | DateTime.now() in domain code | inject a clock | regex | packages/domain/lib/src/entries/entry.dart | #709 | enforced |
| domain-flutter-import | Flutter or dart:ui import in domain code | keep domain pure Dart | regex | none | #709 | enforced |
| widget-build-method | Widget _buildX() method | use a local or its own StatelessWidget | regex | none | #709 | enforced |
| lint-suppression | ignore or ignore_for_file comment | fix the lint or surface the exception to the owner | regex | none | #709 | enforced |
| plain-http | plain http:// URL | use https:// | regex | none | #709 | enforced |
| app-wall-clock | DateTime.now() outside boot wiring | inject a clock | regex | app/lib/boot/ | #709 | enforced |
| golden-test | golden test during the UI revamp | test behavior, not visuals | regex | none | #709 | enforced |
| then-chain | .then() chain | use async/await | regex | none | #709 | enforced |
| ui-boundary-import | app/lib/ui import from ledger/ or settings/ | read through a view model; only settings/display_preferences.dart is allowed | regex | app/lib/settings/display_preferences.dart | #709 | enforced |
