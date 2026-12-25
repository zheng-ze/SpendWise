import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/percent_shares.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:test_support/ledger_properties.dart';

import 'property_run_settings.dart';

const _runs = 200;
const _windowDays = 200;
const _timeout = Timeout(Duration(minutes: 5));

final Decimal _whole = Decimal.fromInt(100);

void main() {
  property('shares of any amounts sum to 100, seed $propertySeed', () {
    forAll(
      list(integer(min: 1, max: 1000000), minLength: 1, maxLength: 20),
      _expectWholeShares,
      seed: propertySeed,
      maxExamples: propertyRuns(_runs),
    );
  });

  property('breakdown shares sum to 100, seed $propertySeed', () {
    var rows = 0;
    var hasFailed = false;
    forAll(
      ledgerOps(),
      (ops) {
        var passed = false;
        try {
          rows += _expectWholeBreakdowns(ledgerAfter(ops));
          passed = true;
        } finally {
          hasFailed = hasFailed || !passed;
        }
      },
      seed: propertySeed,
      maxExamples: propertyRuns(_runs),
      tearDownAll: () {
        if (hasFailed) return;
        expect(rows, isPositive);
      },
    );
  }, timeout: _timeout);
}

void _expectWholeShares(List<int> cents) {
  final amounts = [for (final value in cents) Decimal.fromInt(value)];
  final total = amounts.fold(Decimal.zero, (sum, amount) => sum + amount);

  final shares = largestRemainderSharePercents(
    amounts: amounts,
    total: total,
    tieOrder: (a, b) => a.compareTo(b),
  );

  expect(shares, hasLength(amounts.length));
  expect(shares.fold(Decimal.zero, (sum, share) => sum + share), _whole);
}

int _expectWholeBreakdowns(LedgerState ledger) {
  final end = addDays(ledgerPropertyEpoch, _windowDays);
  final window = DateRange(ledgerPropertyEpoch, end);
  final items = analysisItems(ledger);
  var rows = 0;
  for (final kind in CategoryKind.values) {
    for (final level in BreakdownLevel.values) {
      final breakdown = categoryBreakdown(
        items: items,
        state: ledger,
        window: window,
        kind: kind,
        level: level,
      );
      final shares = breakdown.rows.map((row) => row.sharePercent);
      final total = shares.fold(Decimal.zero, (sum, share) => sum + share);
      expect(total, breakdown.rows.isEmpty ? Decimal.zero : _whole);
      rows += breakdown.rows.length;
    }
  }
  return rows;
}
