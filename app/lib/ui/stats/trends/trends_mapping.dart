import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/summaries/trends_page.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_average_comparison.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';
import 'package:spendwise/ui/stats/trends/trends_whole_period.dart';

// MARK: - Constants
const _spentLabel = 'Spent';
const _earnedLabel = 'Earned';
const _noExpensesMessage = 'No expenses recorded';
const _noIncomeMessage = 'No income recorded';
const _pagePrevious = -1;
const _pageNext = 1;

// MARK: - Mapping
/// The inputs both mode mappers share, with the labels and rows they build
/// from a [TrendsPage]. It issues no query; [readTiles] is the one seam the
/// ready body calls, so an empty ledger never reads a tile.
class TrendsMapping {
  const TrendsMapping({
    required this.page,
    required this.intent,
    required this.categories,
    required this.preferences,
    required this.revision,
    required this.readTiles,
  });

  final TrendsPage page;
  final TrendsIntent intent;
  final Map<String, TrendsCategory> categories;
  final TrendsBreakdownPreferences preferences;
  final int revision;
  final TrendsTiles Function() readTiles;

  CategoryKind get kind => intent.kind;

  AnalysisPeriodMode get mode => intent.mode;

  DateTime get selectedPeriod => switch (mode) {
    AnalysisPeriodMode.month => monthStartOf(page.basis.selected),
    AnalysisPeriodMode.year => DateTime.utc(page.basis.selected),
  };

  TrendsPeriodRow periodRow(String rangeLabel) {
    final grid = page.context.grid(mode);
    final allowsEmptyNavigation = mode == AnalysisPeriodMode.month;
    final pageable = allowsEmptyNavigation || !page.isEmptyLedger;
    return TrendsPeriodRow(
      rangeLabel: rangeLabel,
      previousEnabled: pageable && grid.canPage(page.basis.end, _pagePrevious),
      nextEnabled: pageable && grid.canPage(page.basis.end, _pageNext),
    );
  }

  TrendsHeadline headline(String title, Decimal total, int itemCount) {
    final expense = kind == CategoryKind.expense;
    final amountKind = expense ? AmountKind.expense : AmountKind.income;
    final sublabel = expense ? _spentLabel : _earnedLabel;
    if (itemCount == 0) {
      return TrendsHeadline(
        title: title,
        sublabel: sublabel,
        amountKind: amountKind,
        emptyMessage: expense ? _noExpensesMessage : _noIncomeMessage,
      );
    }
    return TrendsHeadline(
      title: title,
      sublabel: sublabel,
      amountKind: amountKind,
      amount: formatSignedMoney(total, kind: amountKind),
    );
  }

  TrendsBreakdown breakdown() {
    final source = page.selectedBreakdown;
    if (source.rows.isEmpty) {
      return TrendsEmptyBreakdown(
        sourceRevision: revision,
        period: selectedPeriod,
        kind: kind,
        mode: mode,
        preferences: preferences,
      );
    }
    final rows = [
      for (final row in source.rows)
        projectBreakdownRow(
          row,
          categories: categories,
          period: selectedPeriod,
          mode: mode,
          kind: kind,
        ),
    ];
    return TrendsBreakdown(
      sourceRevision: revision,
      period: selectedPeriod,
      kind: kind,
      mode: mode,
      preferences: preferences,
      total: source.total,
      rows: rows,
    );
  }

  TrendsAverageComparison? averageComparison(TrendsBreakdown breakdown) {
    return projectTrendsAverageComparison(
      breakdown: breakdown,
      averages: page.period.averages.rows,
      mode: mode,
      kind: kind,
    );
  }

  TrendsWholePeriod wholePeriod(String rangeLabel) {
    return projectWholePeriod(
      page.period,
      categories: categories,
      preferences: preferences,
      period: selectedPeriod,
      mode: mode,
      kind: kind,
      revision: revision,
      rangeLabel: rangeLabel,
    );
  }
}
