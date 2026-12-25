import 'package:analysis/budgets/budget_counted_entries.dart';
import 'package:analysis/budgets/budget_spend.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:test_support/ledger_properties.dart';

import 'property_run_settings.dart';

const _runs = 200;
const _months = 4;
const _timeout = Timeout(Duration(minutes: 5));

void main() {
  property('budget spend equals its counted total, seed $propertySeed', () {
    var counted = 0;
    var hasFailed = false;
    forAll(
      ledgerOps(),
      (ops) {
        var passed = false;
        try {
          counted += _expectSameSpend(_budgeted(ledgerAfter(ops)));
          passed = true;
        } finally {
          hasFailed = hasFailed || !passed;
        }
      },
      seed: propertySeed,
      maxExamples: propertyRuns(_runs),
      tearDownAll: () {
        if (hasFailed) return;
        expect(counted, isPositive);
      },
    );
  }, timeout: _timeout);
}

LedgerState _budgeted(LedgerState ledger) {
  final scopes = [null, ...ledger.activeCategories];
  final taken = {for (final budget in ledger.budgets.values) budget.categoryID};
  for (final scope in scopes) {
    if (!taken.contains(scope)) ledger.addBudget(scope, Decimal.one);
  }
  return ledger;
}

int _expectSameSpend(LedgerState ledger) {
  final items = analysisItems(ledger);
  var counted = 0;
  for (final budget in ledger.budgets.values) {
    for (var month = 1; month <= _months; month++) {
      final at = YearMonth(ledgerPropertyEpoch.year, month);
      final rows = budgetCountedEntries(budget, at, ledger);
      final spend = budgetSpend(budget, at, items, ledger);
      expect(spend, budgetCountedTotal(rows), reason: '$budget $at');
      counted += rows.length;
    }
  }
  return counted;
}
