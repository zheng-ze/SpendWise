import 'dart:math' as math;

import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:meta/meta.dart';

// MARK: - Constants
const monthsPerYear = 12;
const _yearSpan = 3;
// The complete calendar years inside DateTime's range of -271821 through 275760.
const _minimumCompleteYear = -271820;
const _maximumCompleteYear = 275759;
const _firstCompleteYearEnd =
    _minimumCompleteYear * monthsPerYear + monthsPerYear - 1;
const _lastCompleteYearEnd =
    _maximumCompleteYear * monthsPerYear + monthsPerYear - 1;

// MARK: - Calendar
int monthSerial(DateTime day) => day.year * monthsPerYear + day.month - 1;

int _floorDivide(int value, int divisor) =>
    value >= 0 ? value ~/ divisor : -((-value + divisor - 1) ~/ divisor);

DateTime monthStartOf(int serial) =>
    DateTime.utc(yearOfMonth(serial), monthNumberOf(serial), 1);

int monthNumberOf(int serial) => serial % monthsPerYear + 1;

int yearOfMonth(int serial) => _floorDivide(serial, monthsPerYear);

/// The first day of the month with serial [value] in month mode, or of the
/// year [value] in year mode.
DateTime periodStartOf(AnalysisPeriodMode mode, int value) => switch (mode) {
  AnalysisPeriodMode.month => monthStartOf(value),
  AnalysisPeriodMode.year => DateTime.utc(value),
};

// MARK: - Grid
@immutable
class TrendsGrid {
  const TrendsGrid({
    required this.span,
    required this.alignmentAnchor,
    required this.currentSelection,
    required this.maximumEnd,
    required this.earliestEnd,
  });

  final int span;
  final int alignmentAnchor;
  final int currentSelection;
  final int maximumEnd;
  final int? earliestEnd;

  int alignedEnd(int requested) {
    final capped = math.min(requested, maximumEnd);
    final end =
        alignmentAnchor - span * _floorDivide(alignmentAnchor - capped, span);
    final earliest = earliestEnd;
    return earliest == null ? end : math.max(end, earliest);
  }

  int clampSelected(int selected, int end) =>
      selected.clamp(end - (span - 1), end);

  TrendsBasis basis(int requestedEnd, int requestedSelected) {
    final end = alignedEnd(requestedEnd);
    return TrendsBasis(
      end: end,
      selected: clampSelected(requestedSelected, end),
    );
  }

  bool canPage(int end, int direction) {
    final target = end + direction * span;
    final earliest = earliestEnd;
    return earliest != null && target >= earliest && target <= maximumEnd;
  }
}

// MARK: - Bounds
@immutable
class TrendsBounds {
  const TrendsBounds({
    required this.earliestMonthEnd,
    required this.earliestYearEnd,
  });

  factory TrendsBounds.fromFirstRecord(DateTime? first, int currentMonth) {
    final currentYear = yearOfMonth(currentMonth);
    final firstMonth = first == null ? null : monthSerial(first);
    final monthBack = firstMonth == null || firstMonth > currentMonth
        ? 0
        : monthsPerYear * ((currentMonth - firstMonth) ~/ monthsPerYear);
    final firstYear = first?.year;
    final yearBack = firstYear == null || firstYear > currentYear
        ? 0
        : _yearSpan * ((currentYear - firstYear) ~/ _yearSpan);
    return TrendsBounds(
      earliestMonthEnd: currentMonth - monthBack,
      earliestYearEnd: currentYear - yearBack,
    );
  }

  final int earliestMonthEnd;
  final int earliestYearEnd;
}

// MARK: - Context
@immutable
class TrendsContext {
  const TrendsContext({required this.currentMonth, this.bounds});

  factory TrendsContext.forToday(DateTime today, {TrendsBounds? bounds}) =>
      TrendsContext(currentMonth: monthSerial(today), bounds: bounds);

  final int currentMonth;
  final TrendsBounds? bounds;

  TrendsGrid grid(AnalysisPeriodMode mode) => switch (mode) {
    AnalysisPeriodMode.month => TrendsGrid(
      span: monthsPerYear,
      alignmentAnchor:
          yearOfMonth(currentMonth) * monthsPerYear + monthsPerYear - 1,
      currentSelection: currentMonth,
      maximumEnd: _lastCompleteYearEnd,
      earliestEnd: _firstCompleteYearEnd,
    ),
    AnalysisPeriodMode.year => TrendsGrid(
      span: _yearSpan,
      alignmentAnchor: yearOfMonth(currentMonth),
      currentSelection: yearOfMonth(currentMonth),
      maximumEnd: yearOfMonth(currentMonth),
      earliestEnd: bounds?.earliestYearEnd,
    ),
  };
}

// MARK: - Basis
@immutable
class TrendsBasis {
  const TrendsBasis({required this.end, required this.selected});

  final int end;
  final int selected;
}
