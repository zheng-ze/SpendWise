import 'package:analysis/budgets/budget_counted_entries.dart';
import 'package:analysis/budgets/budget_spend.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/analysis_item_list.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/builders.dart';
import 'package:test_support/test_support.dart';

import 'generated/budget_cases.g.dart';

Set<String> _pocketsOf(String owner) => {
  for (final holder in budgetHolders)
    if (holder.pocketOf == owner) holder.id,
};

MoneySource _source(HolderCase holder) {
  if (holder.pocketOf != null) {
    return MoneySource.pocket(
      pocket(holder.id, incomingTransfersAsExpenses: holder.flagged),
    );
  }
  return MoneySource.account(
    account(
      holder.id,
      type: AccountType.values.byName(holder.type),
      incomingTransfersAsExpenses: holder.flagged,
      subPocketIDs: _pocketsOf(holder.id),
    ),
  );
}

TransactionCategory _category(CategoryCase row) => category(
  row.id,
  parent: row.parent,
  includeInAnalysis: row.included,
  kind: row.income ? CategoryKind.income : CategoryKind.expense,
);

Entry _entry(EntryCase row) => entry(
  amount: dec(row.amount),
  date: DateTime.utc(row.year, row.month, row.day, 0, 0, 0, 0, row.microsecond),
  sourceID: row.source,
  destinationID: row.destination,
  categoryID: row.category,
  includeInAnalysis: row.included,
);

class _Case {
  _Case(this.data)
    : entries = [for (final row in data.entries) _entry(row)],
      budgets = [
        for (final row in data.budgets)
          Budget(categoryID: row.category, limit: dec(row.limit)),
      ];

  final BudgetCase data;
  final List<Entry> entries;
  final List<Budget> budgets;

  YearMonth get month => YearMonth(data.year, data.month);

  late final LedgerState ledger = LedgerState(
    moneySources: {for (final row in budgetHolders) row.id: _source(row)},
    categories: {for (final row in budgetCategories) row.id: _category(row)},
    entries: {for (final row in entries) row.id: row},
  );

  late final List<AnalysisItem> items = analysisItems(ledger);

  Iterable<Budget> get categoryBudgets =>
      budgets.where((budget) => budget.categoryID != null);
}

typedef _Spend = Decimal Function(Budget budget, _Case run);
typedef _Cap = Decimal? Function(_Case run);

Decimal _realSpend(Budget budget, _Case run) =>
    budgetSpend(budget, run.month, run.items, run.ledger);

Decimal? _realCap(_Case run) =>
    derivedAllSpendingCap(run.categoryBudgets, run.ledger);

Decimal _ignoringSubcategories(Budget budget, _Case run) {
  final categoryID = budget.categoryID;
  return run.items.total(
    kind: CategoryKind.expense,
    buckets: categoryID == null ? null : {categoryID},
    interval: monthWindow(DateTime.utc(run.month.year, run.month.month)),
  );
}

Decimal _countingExcluded(Budget budget, _Case run) {
  final everyCategory = {
    for (final row in budgetCategories)
      row.id: category(row.id, parent: row.parent),
  };
  final ledger = LedgerState(
    moneySources: run.ledger.moneySources,
    categories: everyCategory,
    entries: run.ledger.entries,
  );
  return budgetSpend(budget, run.month, analysisItems(ledger), ledger);
}

Decimal? _capOfEveryBudget(_Case run) {
  final budgets = run.categoryBudgets;
  if (budgets.isEmpty) return null;

  return budgets.fold<Decimal>(Decimal.zero, (sum, b) => sum + b.limit);
}

bool _spendDiffers(BudgetCase data, _Spend spend) {
  final run = _Case(data);
  return data.budgets.indexed.any(
    (row) => spend(run.budgets[row.$1], run) != dec(row.$2.spend),
  );
}

bool _capDiffers(BudgetCase data, _Cap cap) {
  final expected = data.cap;
  return cap(_Case(data)) != (expected == null ? null : dec(expected));
}

void _expectRows(_Case run, Budget budget, BudgetScopeCase expected) {
  final rows = budgetCountedEntries(budget, run.month, run.ledger);
  final reason = expected.category ?? 'all spending';

  expect(
    [for (final row in rows) (run.entries.indexOf(row.entry), row.amount)],
    [for (final row in expected.rows) (row.entry, dec(row.amount))],
    reason: reason,
  );
  expect(budgetCountedTotal(rows), dec(expected.spend), reason: reason);
}

void _expectCase(BudgetCase data) {
  final run = _Case(data);
  final expectedCap = data.cap;

  for (final (index, expected) in data.budgets.indexed) {
    final budget = run.budgets[index];
    expect(
      _realSpend(budget, run),
      dec(expected.spend),
      reason: expected.category ?? 'all spending',
    );
    _expectRows(run, budget, expected);
  }
  expect(monthExpenseSpend(run.month, run.items), dec(data.monthSpend));
  expect(_realCap(run), expectedCap == null ? null : dec(expectedCap));
}

void main() {
  group('proof cases', () {
    for (final data in budgetCases) {
      test(data.name, () => _expectCase(data));
    }
  });

  test('the holders count transfers as expenses as the cases state', () {
    final ledger = _Case(budgetCases.first).ledger;

    for (final holder in budgetHolders) {
      expect(
        Accounting.expensingType(holder.id, ledger) != null,
        holder.expenses,
        reason: holder.id,
      );
    }
  });

  group('the proof cases', () {
    test('agree with the real spend and cap', () {
      expect(
        budgetCases.where((data) => _spendDiffers(data, _realSpend)),
        isEmpty,
      );
      expect(budgetCases.where((data) => _capDiffers(data, _realCap)), isEmpty);
    });

    for (final (name, spend) in <(String, _Spend)>[
      ('ignores subcategories', _ignoringSubcategories),
      ('counts excluded categories', _countingExcluded),
    ]) {
      test('catch a spend that $name', () {
        expect(
          budgetCases.where((data) => _spendDiffers(data, spend)),
          isNotEmpty,
        );
      });
    }

    test('catch a cap that adds a subcategory on top of its parent', () {
      expect(
        budgetCases.where((data) => _capDiffers(data, _capOfEveryBudget)),
        isNotEmpty,
      );
    });
  });
}
