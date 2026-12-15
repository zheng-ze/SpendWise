import 'package:analysis/insights/completeness.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:decimal/decimal.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

enum ComparedWithUsualState { available, notEnoughData }

// MARK: - Result

class ComparedWithUsual extends Equatable {
  const ComparedWithUsual({
    required this.selectedMonth,
    required this.kind,
    required this.firstRecordMonth,
    required this.observedWindow,
    required this.elapsedDayCount,
    required this.observedTotal,
    required this.state,
    required this.baselineWindows,
    required this.baselineTotal,
    required this.usualMean,
  });

  final DateTime selectedMonth;

  final CategoryKind kind;

  final DateTime? firstRecordMonth;

  final DateRange observedWindow;

  final int elapsedDayCount;

  final Decimal observedTotal;

  final ComparedWithUsualState state;

  final List<DateRange> baselineWindows;

  final Decimal? baselineTotal;

  final Decimal? usualMean;

  @override
  List<Object?> get props => [
    selectedMonth,
    kind,
    firstRecordMonth,
    observedWindow,
    elapsedDayCount,
    observedTotal,
    state,
    baselineWindows,
    baselineTotal,
    usualMean,
  ];
}

// MARK: - Baselines

List<DateRange>? previousCompleteMonthWindows({
  required DateTime selectedMonth,
  required int elapsedDayCount,
  required DateTime? firstRecordMonth,
  required DateTime today,
}) {
  final selected = monthWindow(selectedMonth).start;
  final selectedLength = daysInMonth(selected);
  if (elapsedDayCount < 1 || elapsedDayCount > selectedLength) {
    throw ArgumentError.value(
      elapsedDayCount,
      'elapsedDayCount',
      'Must be within the selected month.',
    );
  }
  final day = startOfDayUtc(today);
  final windows = <DateRange>[];
  for (var back = 3; back >= 1; back--) {
    final baseline = DateTime.utc(selected.year, selected.month - back, 1);
    if (classifyPeriod(
          window: monthWindow(baseline),
          firstRecordMonth: firstRecordMonth,
          today: day,
        ) !=
        PeriodCompleteness.complete) {
      return null;
    }
    final elapsed = elapsedDayCount.clamp(1, daysInMonth(baseline));
    windows.add(DateRange(baseline, baseline.add(Duration(days: elapsed))));
  }
  return List.unmodifiable(windows);
}

// MARK: - Query

ComparedWithUsual comparedWithUsual({
  required Iterable<AnalysisItem> items,
  required DateTime selectedMonth,
  required CategoryKind kind,
  required DateTime? firstRecordMonth,
  required DateTime today,
}) {
  final selected = monthWindow(selectedMonth).start;
  final day = startOfDayUtc(today);
  final currentMonth = monthWindow(day).start;
  final DateRange observedWindow;
  final int elapsedDayCount;
  if (selected == currentMonth) {
    observedWindow = DateRange(selected, day.add(const Duration(days: 1)));
    elapsedDayCount = day.day;
  } else {
    observedWindow = monthWindow(selected);
    elapsedDayCount = daysInMonth(selected);
  }
  final ofKind = items.where((item) => item.kind == kind).toList();
  var observedTotal = Decimal.zero;
  for (final item in ofKind) {
    if (!observedWindow.contains(item.date)) continue;
    observedTotal += item.amount;
  }
  final baselines = previousCompleteMonthWindows(
    selectedMonth: selected,
    elapsedDayCount: elapsedDayCount,
    firstRecordMonth: firstRecordMonth,
    today: day,
  );
  if (baselines == null) {
    return ComparedWithUsual(
      selectedMonth: selected,
      kind: kind,
      firstRecordMonth: firstRecordMonth,
      observedWindow: observedWindow,
      elapsedDayCount: elapsedDayCount,
      observedTotal: observedTotal,
      state: ComparedWithUsualState.notEnoughData,
      baselineWindows: const [],
      baselineTotal: null,
      usualMean: null,
    );
  }
  var baselineTotal = Decimal.zero;
  for (final item in ofKind) {
    for (final window in baselines) {
      if (!window.contains(item.date)) continue;
      baselineTotal += item.amount;
      break;
    }
  }
  return ComparedWithUsual(
    selectedMonth: selected,
    kind: kind,
    firstRecordMonth: firstRecordMonth,
    observedWindow: observedWindow,
    elapsedDayCount: elapsedDayCount,
    observedTotal: observedTotal,
    state: ComparedWithUsualState.available,
    baselineWindows: baselines,
    baselineTotal: baselineTotal,
    usualMean: (baselineTotal / Decimal.fromInt(3)).toDecimal(
      scaleOnInfinitePrecision: 12,
    ),
  );
}
