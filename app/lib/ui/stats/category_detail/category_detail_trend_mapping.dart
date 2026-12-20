import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/category_detail/category_detail.dart';
import 'package:analysis/category_detail/category_detail_page.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/analysis_bucket_name.dart';
import 'package:spendwise/ui/format/chart_value.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_body.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_body_mapping.dart';
import 'package:spendwise/ui/stats/category_detail/category_scope.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

CategoryDetailTrendBody mapCategoryDetailTrend({
  required CategoryDetailPage page,
  required CategoryScope scope,
  required LedgerView state,
}) {
  final spread = page.spread;
  final mode = spread.mode;
  final bars = spread.slots.map((slot) {
    final label = mode == AnalysisPeriodMode.month
        ? formatMonthInitial(slot.period)
        : formatYearLabel(slot.period);
    final semanticLabel = mode == AnalysisPeriodMode.month
        ? formatMonthNameYear(slot.period)
        : formatYearLabel(slot.period);
    return TrendsBar(
      label: label,
      semanticLabel: semanticLabel,
      value: chartValue(slot.total),
    );
  }).toList();
  final periodRow = _trendPeriodRow(
    spread.slots,
    mode,
    page.basis,
    page.context,
  );
  final selection = spread.selection;
  return CategoryDetailTrendBody(
    mode: mode,
    period: periodRow,
    bars: List.unmodifiable(bars),
    selectedIndex: page.selectedIndex,
    selection: selection == null
        ? null
        : _trendSelection(
            period: page.selectedPeriod,
            mode: mode,
            categoryPeriod: page.period,
            selection: selection,
            scope: scope,
            state: state,
          ),
  );
}

TrendsPeriodRow _trendPeriodRow(
  List<CategoryDetailSlot> slots,
  AnalysisPeriodMode mode,
  TrendsBasis basis,
  TrendsContext context,
) {
  final first = slots.firstOrNull?.period;
  final last = slots.lastOrNull?.period;
  String label(DateTime period) => mode == AnalysisPeriodMode.month
      ? formatMonthLabel(period)
      : formatYearLabel(period);
  final rangeLabel = first == null || last == null
      ? ''
      : '${label(first)} - ${label(last)}';
  final grid = context.grid(mode);
  return TrendsPeriodRow(
    rangeLabel: rangeLabel,
    previousEnabled: grid.canPage(basis.end, -1),
    nextEnabled: grid.canPage(basis.end, 1),
  );
}

CategoryDetailTrendSelection _trendSelection({
  required DateTime period,
  required AnalysisPeriodMode mode,
  required CategoryDetailPeriod categoryPeriod,
  required CategoryDetailSelection selection,
  required CategoryScope scope,
  required LedgerView state,
}) {
  final title = mode == AnalysisPeriodMode.month
      ? formatMonthNameYear(period)
      : formatYearLabel(period);
  final scopeName = _scopeName(categoryPeriod, scope, state);
  final amountKind = amountKindOf(categoryPeriod.kind);
  final headline = TrendsHeadline(
    title: title,
    sublabel: scopeName,
    amountKind: amountKind,
    amount: formatSignedMoney(selection.total, kind: amountKind),
  );
  final rows = <TransactionRow>[];
  for (final id in selection.entryIDs) {
    final entry = state.entries[id];
    if (entry == null) continue;
    rows.add(
      categoryDetailEntryRow(
        entry,
        state,
        categoryPeriod.mainID,
        categoryPeriod.mainCategory?.name ?? uncategorizedName,
        dated: true,
      ),
    );
  }
  return CategoryDetailTrendSelection(headline: headline, rows: rows);
}

String _scopeName(
  CategoryDetailPeriod period,
  CategoryScope scope,
  LedgerView state,
) {
  return switch (scope) {
    AllScope() ||
    DirectScope() => period.mainCategory?.name ?? uncategorizedName,
    SubScope(:final subID) =>
      state.categories[subID]?.name ?? uncategorizedName,
  };
}
