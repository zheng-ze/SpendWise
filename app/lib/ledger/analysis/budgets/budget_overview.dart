import 'package:decimal/decimal.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/ledger/analysis/budgets/budget_spend.dart';

// MARK: - Constants

const _divisionScale = 12;

// MARK: - Results

@immutable
sealed class BudgetAllowance {
  const BudgetAllowance();
}

final class DailyAllowance extends BudgetAllowance {
  const DailyAllowance(this.perDay);

  final Decimal perDay;

  @override
  bool operator ==(Object other) =>
      other is DailyAllowance && other.perDay == perDay;

  @override
  int get hashCode => perDay.hashCode;
}

final class OverBudget extends BudgetAllowance {
  const OverBudget();

  @override
  bool operator ==(Object other) => other is OverBudget;

  @override
  int get hashCode => (OverBudget).hashCode;
}

@immutable
class CategoryBudgetRow {
  const CategoryBudgetRow({
    required this.budgetID,
    required this.categoryID,
    required this.name,
    required this.parentName,
    required this.limit,
    required this.spend,
    required this.allowance,
  });

  final String budgetID;

  final String categoryID;

  final String name;

  final String? parentName;

  final Decimal limit;

  final Decimal spend;

  final BudgetAllowance? allowance;

  Decimal get remaining => limit - spend;

  Decimal get utilizationRatio =>
      (spend / limit).toDecimal(scaleOnInfinitePrecision: _divisionScale);

  @override
  bool operator ==(Object other) {
    return other is CategoryBudgetRow &&
        other.budgetID == budgetID &&
        other.categoryID == categoryID &&
        other.name == name &&
        other.parentName == parentName &&
        other.limit == limit &&
        other.spend == spend &&
        other.allowance == allowance;
  }

  @override
  int get hashCode => Object.hash(
    budgetID,
    categoryID,
    name,
    parentName,
    limit,
    spend,
    allowance,
  );
}

@immutable
class AllSpending {
  const AllSpending({
    required this.cap,
    required this.capBudgetID,
    required this.spent,
    required this.allowance,
  });

  final Decimal? cap;

  final String? capBudgetID;

  final Decimal spent;

  final BudgetAllowance? allowance;

  Decimal? get remaining {
    final limit = cap;
    return limit == null ? null : limit - spent;
  }

  @override
  bool operator ==(Object other) {
    return other is AllSpending &&
        other.cap == cap &&
        other.capBudgetID == capBudgetID &&
        other.spent == spent &&
        other.allowance == allowance;
  }

  @override
  int get hashCode => Object.hash(cap, capBudgetID, spent, allowance);
}

@immutable
class BudgetsOverview {
  BudgetsOverview({
    required this.month,
    required this.allSpending,
    required List<CategoryBudgetRow> categoryBudgets,
  }) : categoryBudgets = List.unmodifiable(categoryBudgets);

  final YearMonth month;

  final AllSpending allSpending;

  final List<CategoryBudgetRow> categoryBudgets;

  bool get hasBudgets =>
      allSpending.capBudgetID != null || categoryBudgets.isNotEmpty;

  @override
  bool operator ==(Object other) {
    return other is BudgetsOverview &&
        other.month == month &&
        other.allSpending == allSpending &&
        listEquals(other.categoryBudgets, categoryBudgets);
  }

  @override
  int get hashCode =>
      Object.hash(month, allSpending, Object.hashAll(categoryBudgets));
}

// MARK: - Projection

BudgetsOverview budgetsOverview({
  required LedgerState state,
  required List<AnalysisItem> items,
  required YearMonth month,
  required DateTime today,
}) {
  final budgets = state.budgets.values;
  final unscoped = budgets.where((b) => b.categoryID == null).firstOrNull;
  final scoped = budgets.where((b) => b.categoryID != null).toList();
  final rows = [
    for (final b in scoped)
      _row(b, b.categoryID ?? '', month, items, state, today),
  ]..sort(_compareUtilization);
  final cap = unscoped == null
      ? derivedAllSpendingCap(scoped, state)
      : unscoped.limit;
  final spent = monthExpenseSpend(month, items);
  final allSpending = AllSpending(
    cap: cap,
    capBudgetID: unscoped?.id,
    spent: spent,
    allowance: cap == null ? null : _allowance(cap, spent, month, today),
  );

  return BudgetsOverview(
    month: month,
    allSpending: allSpending,
    categoryBudgets: rows,
  );
}

CategoryBudgetRow _row(
  Budget budget,
  String categoryID,
  YearMonth month,
  List<AnalysisItem> items,
  LedgerState state,
  DateTime today,
) {
  final category = state.categories[categoryID];
  if (category == null) {
    throw StateError('Budget ${budget.id} names a missing category.');
  }
  final parentID = category.parentID;
  final spend = budgetSpend(budget, month, items, state);
  return CategoryBudgetRow(
    budgetID: budget.id,
    categoryID: categoryID,
    name: category.name,
    parentName: parentID == null ? null : state.categories[parentID]?.name,
    limit: budget.limit,
    spend: spend,
    allowance: _allowance(budget.limit, spend, month, today),
  );
}

int _compareUtilization(CategoryBudgetRow a, CategoryBudgetRow b) {
  final byRatio = (b.spend * a.limit).compareTo(a.spend * b.limit);
  if (byRatio != 0) return byRatio;
  final byName = a.name.trim().toLowerCase().compareTo(
    b.name.trim().toLowerCase(),
  );
  if (byName != 0) return byName;
  return normalizedID(a.budgetID).compareTo(normalizedID(b.budgetID));
}

BudgetAllowance? _allowance(
  Decimal limit,
  Decimal spent,
  YearMonth month,
  DateTime today,
) {
  final day = startOfDayUtc(today);
  if (day.year != month.year || day.month != month.month) return null;
  if (spent >= limit) return const OverBudget();
  final daysAfterToday = daysInMonth(day) - day.day;
  if (daysAfterToday <= 0) return null;
  final perDay = ((limit - spent) / Decimal.fromInt(daysAfterToday)).toDecimal(
    scaleOnInfinitePrecision: _divisionScale,
  );
  return DailyAllowance(perDay);
}
