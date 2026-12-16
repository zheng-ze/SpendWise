import 'package:analysis/breakdowns/analysis_category_scope.dart';
import 'package:analysis/category_detail/category_detail.dart';
import 'package:decimal/decimal.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/analysis_bucket_name.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_body.dart';
import 'package:spendwise/ui/stats/category_detail/category_scope.dart';
import 'package:spendwise/ui/transactions/daily_list/day_sections.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

const _shareDigits = 1;
const _shareScale = 8;
const _entryDateSeparator = ' / ';
final _percentFactor = Decimal.fromInt(100);

CategoryDetailReadyBody mapCategoryDetailBody(
  CategoryDetailPeriod period,
  LedgerView state,
  int revision, {
  CategoryDetailTrendBody? trend,
}) {
  final title = period.mainCategory?.name ?? uncategorizedName;
  final children = period.children.toList();
  children.sort((a, b) => _compareChildren(a, b, period));
  final rows = children
      .map((child) => _childRow(child, period, title))
      .toList();
  if (period.totals.directTotal > Decimal.zero) {
    rows.add(_directRow(period, title));
  }
  rows.sort(_compareRows);
  final sections = _entrySections(period, state, title);
  return CategoryDetailReadyBody(
    sourceRevision: revision,
    mainCategory: period.mainCategory,
    title: title,
    amountKind: amountKindOf(period.kind),
    children: children,
    totals: period.totals,
    chips: _chips(period, children, title),
    breakdown: rows,
    sections: sections,
    firstRecord: period.firstRecord,
    showSubcategories: children.isNotEmpty && period.scope is AllCategoryScope,
    trend: trend,
  );
}

int _compareChildren(
  TransactionCategory a,
  TransactionCategory b,
  CategoryDetailPeriod period,
) {
  final amounts = period.totals.childTotals;
  final byAmount = (amounts[b.id] ?? Decimal.zero).compareTo(
    amounts[a.id] ?? Decimal.zero,
  );
  if (byAmount != 0) return byAmount;
  final byName = a.name.compareTo(b.name);
  return byName != 0 ? byName : a.id.compareTo(b.id);
}

int _compareRows(CategoryDetailBreakdownRow a, CategoryDetailBreakdownRow b) {
  final byAmount = b.total.compareTo(a.total);
  if (byAmount != 0) return byAmount;
  final byName = a.label.compareTo(b.label);
  return byName != 0 ? byName : a.id.compareTo(b.id);
}

String _share(Decimal total, Decimal parent, String name) {
  final share = parent == Decimal.zero
      ? Decimal.zero
      : (total * _percentFactor / parent).toDecimal(
          scaleOnInfinitePrecision: _shareScale,
        );
  return '${formatFixedPercent(share, fractionDigits: _shareDigits)}% of $name';
}

CategoryDetailBreakdownRow _childRow(
  TransactionCategory child,
  CategoryDetailPeriod period,
  String title,
) {
  final total = period.totals.childTotals[child.id] ?? Decimal.zero;
  return CategoryDetailBreakdownRow(
    id: child.id,
    label: child.name,
    scope: SubScope(child.id),
    total: total,
    shareLabel: _share(total, period.totals.mainTotal, title),
    savedHex: child.colorHex,
  );
}

CategoryDetailBreakdownRow _directRow(
  CategoryDetailPeriod period,
  String title,
) {
  final total = period.totals.directTotal;
  return CategoryDetailBreakdownRow(
    id: period.mainID,
    label: 'Direct to $title',
    scope: const DirectScope(),
    total: total,
    shareLabel: _share(total, period.totals.mainTotal, title),
    savedHex: period.mainCategory?.colorHex,
  );
}

List<CategoryDetailScopeChip> _chips(
  CategoryDetailPeriod period,
  List<TransactionCategory> children,
  String title,
) {
  if (children.isEmpty) return const [];
  final scope = period.scope;
  final chips = <CategoryDetailScopeChip>[
    CategoryDetailScopeChip(
      label: 'All $title',
      scope: const AllScope(),
      selected: scope is AllCategoryScope,
    ),
  ];
  for (final child in children) {
    chips.add(
      CategoryDetailScopeChip(
        label: child.name,
        scope: SubScope(child.id),
        selected: scope is SubCategoryScope && scope.subID == child.id,
      ),
    );
  }
  chips.add(
    CategoryDetailScopeChip(
      label: 'Direct to $title',
      scope: const DirectScope(),
      selected: scope is DirectCategoryScope,
    ),
  );
  return List.unmodifiable(chips);
}

List<DaySection> _entrySections(
  CategoryDetailPeriod period,
  LedgerView state,
  String title,
) {
  final byDay = <DateTime, List<TransactionRow>>{};
  final income = <DateTime, Decimal>{};
  final expenses = <DateTime, Decimal>{};
  for (final id in period.entryIDs) {
    final entry = state.entries[id];
    if (entry == null) continue;
    final day = startOfDayUtc(entry.date);
    final row = categoryDetailEntryRow(entry, state, period.mainID, title);
    (byDay[day] ??= []).add(row);
    final totals = row.amountKind == AmountKind.income ? income : expenses;
    totals[day] = (totals[day] ?? Decimal.zero) + entry.amount.abs();
  }
  return List.unmodifiable(
    byDay.entries.map((day) {
      return DaySection(
        date: day.key,
        rows: List.unmodifiable(day.value),
        income: income[day.key] ?? Decimal.zero,
        expenses: expenses[day.key] ?? Decimal.zero,
      );
    }),
  );
}

TransactionRow categoryDetailEntryRow(
  Entry entry,
  LedgerView state,
  String mainID,
  String title, {
  bool dated = false,
}) {
  final base = transactionRow(entry, state);
  final category = state.categories[entry.categoryID];
  final categoryLabel = entry.categoryID == mainID
      ? 'Direct to $title'
      : category?.name ?? uncategorizedName;
  final categoryAccount = '$categoryLabel / ${base.accountLine}';
  final accountLine = dated
      ? '${formatDayMonthShort(entry.date)}$_entryDateSeparator$categoryAccount'
      : categoryAccount;
  return TransactionRow(
    id: entry.id,
    title: entry.name,
    note: '',
    accountLine: accountLine,
    symbolName: base.symbolName,
    color: base.color,
    amount: base.amount,
    amountKind: base.amountKind,
  );
}
