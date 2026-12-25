import 'package:domain/domain.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:test_support/ledger_properties.dart';

import 'property_run_settings.dart';

const _runs = 100;
const _resolvedDays = 150;
const _laterDays = 60;
const _timeout = Timeout(Duration(minutes: 5));

void main() {
  property('daily and one-off resolution agree, seed $propertySeed', () {
    var generated = 0;
    var hasFailed = false;
    forAll(
      ledgerOps(maxLength: 30),
      (ops) {
        var passed = false;
        try {
          generated += _expectSameResolution(ledgerAfter(ops));
          passed = true;
        } finally {
          hasFailed = hasFailed || !passed;
        }
      },
      seed: propertySeed,
      maxExamples: propertyRuns(_runs),
      tearDownAll: () {
        if (hasFailed) return;
        expect(generated, isPositive);
      },
    );
  }, timeout: _timeout);
}

int _expectSameResolution(LedgerState ledger) {
  final daily = ledger.snapshot();
  final once = ledger.snapshot();
  final end = addDays(ledgerPropertyEpoch, _resolvedDays);
  for (var day = 0; day <= _resolvedDays; day++) {
    daily.resolvePlans(addDays(ledgerPropertyEpoch, day));
  }
  final resolved = once.resolvePlans(end);
  expect(_rowsWithoutCursors(daily), _rowsWithoutCursors(once));

  final rows = ledgerRows(once);
  final again = once.resolvePlans(end);
  expect(again.changes.whereType<UpsertEntry>(), isEmpty);
  expect(ledgerRows(once), rows);

  final later = addDays(end, _laterDays);
  daily.resolvePlans(later);
  once.resolvePlans(later);
  expect(_rowsWithoutCursors(daily), _rowsWithoutCursors(once));
  return resolved.changes.whereType<UpsertEntry>().length;
}

List<Object> _rowsWithoutCursors(LedgerView ledger) {
  final plans = {
    for (final MapEntry(:key, :value) in ledger.plans.entries)
      key: (value.template, value.frequency, value.anchor, value.endDate),
  };
  return [
    ledger.moneySources,
    ledger.entries,
    ledger.binnedEntries,
    ledger.categories,
    plans,
    ledger.budgets,
  ];
}
