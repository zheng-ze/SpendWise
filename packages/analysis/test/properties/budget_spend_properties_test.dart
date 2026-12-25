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
    final failures = FailureTracker();
    forAll(
      ledgerOps(),
      (ops) => failures.track(() {
        counted += _expectSameSpend(_budgeted(ledgerAfter(ops)));
      }),
      seed: propertySeed,
      maxExamples: propertyRuns(_runs),
      tearDownAll: () {
        if (failures.hasFailed) return;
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
      final expected = _spendFromEntries(budget, at, ledger);
      expect(spend, expected, reason: '$budget $at');
      expect(budgetCountedTotal(rows), expected, reason: '$budget $at');
      counted += rows.length;
    }
  }
  return counted;
}

Decimal _spendFromEntries(Budget budget, YearMonth at, LedgerView ledger) {
  final sourceIDs = ledger.moneySources.keys.toSet();
  return ledger.entries.values
      .where((entry) => Accounting.applies(entry, sourceIDs))
      .where((entry) => entry.includeInAnalysis)
      .where((entry) => entry.date.year == at.year)
      .where((entry) => entry.date.month == at.month)
      .fold(Decimal.zero, (sum, entry) => sum + _cost(budget, entry, ledger));
}

Decimal _cost(Budget budget, Entry entry, LedgerView ledger) {
  if (entry.isTransfer) {
    final counts =
        budget.categoryID == null && _expenses(entry.destinationID, ledger);
    return counts ? entry.amount : Decimal.zero;
  }
  if (entry.amount > Decimal.zero) return Decimal.zero;

  final category = ledger.categories[entry.categoryID];
  final parent = ledger.categories[category?.parentID];
  final excluded =
      category?.includeInAnalysis == false ||
      parent?.includeInAnalysis == false;
  final inScope =
      budget.categoryID == null ||
      category?.id == budget.categoryID ||
      parent?.id == budget.categoryID;
  return !excluded && inScope ? -entry.amount : Decimal.zero;
}

bool _expenses(String? holderID, LedgerView ledger) {
  final holder = ledger.moneySources[holderID];
  if (holder == null || !holder.incomingTransfersAsExpenses) return false;

  final account = holder.asAccount ?? ledger.owningAccount(holder.id);
  return account?.type.allowsTransfersAsExpense ?? false;
}
