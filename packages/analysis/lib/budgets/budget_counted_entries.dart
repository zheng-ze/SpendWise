import 'package:analysis/budgets/budget_spend.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

@immutable
class BudgetCountedEntry {
  const BudgetCountedEntry({required this.entry, required this.amount});

  final Entry entry;

  final Decimal amount;
}

// MARK: - Projection

List<BudgetCountedEntry> budgetCountedEntries(
  Budget budget,
  YearMonth month,
  LedgerView state,
) {
  final sourceIDs = state.moneySources.keys.toSet();
  final counted = <BudgetCountedEntry>[];

  for (final entry in state.entries.values) {
    final matching = classify(
      entry,
      sourceIDs,
      state,
    ).where((item) => budgetCountsItem(budget, month, item, state));
    if (matching.isEmpty) continue;

    final amount = matching.fold(
      Decimal.zero,
      (sum, item) => sum + item.amount,
    );
    counted.add(BudgetCountedEntry(entry: entry, amount: amount));
  }
  return counted;
}

Decimal budgetCountedTotal(List<BudgetCountedEntry> counted) =>
    counted.fold(Decimal.zero, (sum, row) => sum + row.amount);
