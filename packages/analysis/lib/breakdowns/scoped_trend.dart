import 'package:analysis/breakdowns/analysis_category_scope.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:analysis/summaries/month_spread.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

enum AnalysisPeriodMode { month, year }

const scopedTrendSlotCount = 12;

const scopedTrendDecemberMonth = 12;

DateTime scopedTrendAnchor(DateTime day, AnalysisPeriodMode mode) {
  return switch (mode) {
    AnalysisPeriodMode.month => monthWindow(day).start,
    AnalysisPeriodMode.year => DateTime.utc(
      day.year,
      scopedTrendDecemberMonth,
      1,
    ),
  };
}

bool isFuturePeriod(DateTime anchor, AnalysisPeriodMode mode, DateTime today) {
  return switch (mode) {
    AnalysisPeriodMode.month => anchor.isAfter(monthWindow(today).start),
    AnalysisPeriodMode.year => anchor.year > today.year,
  };
}

// MARK: - Trend

class ScopedTrend extends Equatable {
  const ScopedTrend({
    required this.mode,
    required this.endMonth,
    required this.kind,
    required this.mainBucketID,
    required this.scope,
    required this.slots,
  });

  final AnalysisPeriodMode mode;

  final DateTime endMonth;

  final CategoryKind kind;

  final String? mainBucketID;

  final AnalysisCategoryScope scope;

  final List<MonthSlot> slots;

  @override
  List<Object?> get props => [mode, endMonth, kind, mainBucketID, scope, slots];
}

// MARK: - Query

ScopedTrend scopedTrend({
  required String? mainBucketID,
  required AnalysisCategoryScope scope,
  required CategoryKind kind,
  required DateTime period,
  required AnalysisPeriodMode mode,
  required DateTime today,
  required LedgerView state,
  required Iterable<AnalysisItem> items,
}) {
  final main = normalizedOptionalID(mainBucketID);
  final day = startOfDayUtc(period);
  final todayDay = startOfDayUtc(today);
  final anchor = scopedTrendAnchor(day, mode);
  if (isFuturePeriod(anchor, mode, todayDay)) {
    throw ArgumentError.value(period, 'period', switch (mode) {
      AnalysisPeriodMode.month => 'Month is in the future.',
      AnalysisPeriodMode.year => 'Year is in the future.',
    });
  }
  final selected = _scopedItems(items, state, main, scope);
  final spread = monthSpread(
    items: selected,
    endMonth: anchor,
    kind: kind,
    firstRecordMonth: null,
    today: todayDay,
  );
  return ScopedTrend(
    mode: mode,
    endMonth: anchor,
    kind: kind,
    mainBucketID: main,
    scope: scope,
    slots: spread.slots,
  );
}

// MARK: - Scoping

List<AnalysisItem> _scopedItems(
  Iterable<AnalysisItem> items,
  LedgerView state,
  String? main,
  AnalysisCategoryScope scope,
) {
  return switch (scope) {
    AllCategoryScope() => [
      for (final item in items)
        if (mainBucketID(item.bucketID, state) == main) item,
    ],
    DirectCategoryScope() => [
      for (final item in items)
        if (normalizedOptionalID(item.bucketID) == main) item,
    ],
    SubCategoryScope(:final subID) => _subscopedItems(
      items,
      state,
      main,
      subID,
    ),
  };
}

List<AnalysisItem> _subscopedItems(
  Iterable<AnalysisItem> items,
  LedgerView state,
  String? main,
  String subID,
) {
  final child = state.categories[subID];
  if (main == null || child == null || child.parentID != main) {
    throw ArgumentError.value(
      subID,
      'scope',
      'Not a subcategory of the main bucket.',
    );
  }
  return [
    for (final item in items)
      if (normalizedOptionalID(item.bucketID) == subID) item,
  ];
}
