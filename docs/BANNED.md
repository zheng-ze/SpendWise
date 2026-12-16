# Banned patterns

One row per ban that tooling enforces or will enforce. `tool/conventions.dart` runs the `regex`
rules and the `packages/spendwise_lints/` analyzer plugin runs the `plugin` rules. Both check edited
files only in the PR gate (`tool/analyze_changed.sh --staged` or `--base <ref>`); `--all` checks the
whole tree. The failure message names the rule id and the alternative.

A test (`tool/test/banned_tracker_test.dart`) fails when an enforced rule has no row, a row has
no check, or the alternative here differs from the one the check reports. Columns are fixed; keep
each row on one line.

To add a ban, register the rule, add its fixtures, add a row, and fix every existing violation in
the same PR.

| Rule id | Banned | Alternative | Mechanism | Seam files | Ticket | Status |
| --- | --- | --- | --- | --- | --- | --- |
| domain-double | double in domain and analysis code | use Decimal | regex | none | #709 | enforced |
| domain-flutter-import | Flutter or dart:ui import in domain and analysis code | keep domain and analysis pure Dart | regex | none | #709 | enforced |
| widget-build-method | Widget _buildX() method | use a local or its own StatelessWidget | regex | none | #709 | enforced |
| lint-suppression | ignore or ignore_for_file comment | fix the lint or surface the exception to the owner | regex | none | #709 | enforced |
| plain-http | plain http:// URL | use https:// | regex | none | #709 | enforced |
| golden-test | golden test during the UI revamp | test behavior, not visuals | regex | none | #709 | enforced |
| then-chain | .then() chain | use async/await | regex | none | #709 | enforced |
| ui-boundary-import | app/lib/ui import from ledger/ or settings/ | read through a view model; only settings/display_preferences.dart is allowed | regex | app/lib/settings/display_preferences.dart | #709 | enforced |
| DATE-1 | .toUtc() | use startOfDayUtc | regex | none | #710 | enforced |
| DATE-2 | .toLocal() | use startOfDayUtc and display-layer formatting in app/lib/ui/format/date_format.dart | regex | none | #710 | enforced |
| DATE-3 | local DateTime(...) constructor | use DateTime.utc(...) or startOfDayUtc, and the injected clock | regex | app/lib/ui/shell/day_ticker.dart, packages/test_support/lib/src/local_time.dart | #710 | enforced |
| DATE-4 | DateTime.parse and DateTime.tryParse | use a parser in the mappers seam that returns startOfDayUtc dates | regex | none | #710 | enforced |
| DATE-5 | DateTime.now() outside the boot clock | use an injected clock | regex | app/lib/boot/providers.dart | #710 | enforced |
| DATE-6 | DateTime.add, DateTime.subtract and difference(...).inDays | use addDays, subtractDays or daysBetween from package:domain/domain.dart | plugin | packages/domain/lib/src/time/ | #710 | enforced |
| DATE-8 | DateTime.now().millisecondsSinceEpoch as an ID or time source | use the injected clock and newID() | regex | none | #710 | enforced |

DATE-7 (comparing `DateTime` values with different `isUtc`) has no row. `isUtc` is a runtime value that
no static check sees, and DATE-1 to DATE-5 remove every source of a non-UTC value in app and package
code.

DATE-9 is the widening of `domain-double` and `domain-flutter-import` to `packages/analysis/lib`. It has
no row of its own.
