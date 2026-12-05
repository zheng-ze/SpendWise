import 'dart:math' as math;

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/ledger/analysis/summaries/month_pace.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';

// MARK: - Constants
const _summarySpentInfix = ' spent by ';
const _summaryUsualInfix = '; usual by now ';
const _summaryEnd = '.';

// MARK: - Types
enum OverviewPaceDirection { ahead, behind }

sealed class OverviewPaceVsUsual {
  const OverviewPaceVsUsual();
}

@immutable
class OverviewPaceHistoryNeeded extends OverviewPaceVsUsual {
  const OverviewPaceHistoryNeeded();

  @override
  bool operator ==(Object other) => other is OverviewPaceHistoryNeeded;

  @override
  int get hashCode => (OverviewPaceHistoryNeeded).hashCode;
}

@immutable
class OverviewPaceAvailable extends OverviewPaceVsUsual {
  const OverviewPaceAvailable({
    required this.gap,
    required this.direction,
    required this.summary,
    required this.monthLabel,
    required this.chart,
  });

  final String gap;
  final OverviewPaceDirection direction;
  final String summary;
  final String monthLabel;
  final OverviewPaceChart chart;

  @override
  bool operator ==(Object other) {
    return other is OverviewPaceAvailable &&
        other.gap == gap &&
        other.direction == direction &&
        other.summary == summary &&
        other.monthLabel == monthLabel &&
        other.chart == chart;
  }

  @override
  int get hashCode => Object.hash(gap, direction, summary, monthLabel, chart);
}

@immutable
class OverviewPaceChart {
  OverviewPaceChart({
    required this.daysInMonth,
    required this.todayDay,
    required List<double> spent,
    required this.usualStart,
    required this.usualEnd,
    required this.maxY,
  }) : spent = List.unmodifiable(spent);

  final int daysInMonth;
  final int todayDay;
  final List<double> spent;
  final double usualStart;
  final double usualEnd;
  final double maxY;

  @override
  bool operator ==(Object other) {
    return other is OverviewPaceChart &&
        other.daysInMonth == daysInMonth &&
        other.todayDay == todayDay &&
        listEquals(other.spent, spent) &&
        other.usualStart == usualStart &&
        other.usualEnd == usualEnd &&
        other.maxY == maxY;
  }

  @override
  int get hashCode => Object.hash(
    daysInMonth,
    todayDay,
    Object.hashAll(spent),
    usualStart,
    usualEnd,
    maxY,
  );
}

// MARK: - Pace vs usual
OverviewPaceVsUsual overviewPaceVsUsual(MonthPace pace) {
  final usual = pace.usual;
  if (usual == null) return const OverviewPaceHistoryNeeded();
  final usualMonth = usual.usualMonth.toDouble();
  final spentSoFar = pace.spentSoFar.toDouble();
  final chart = OverviewPaceChart(
    daysInMonth: pace.daysInMonth,
    todayDay: pace.today.day,
    spent: [for (final day in pace.cumulativeSpend) day.cumulative.toDouble()],
    usualStart: usualMonth / pace.daysInMonth,
    usualEnd: usualMonth,
    maxY: math.max(math.max(usualMonth, spentSoFar), overviewPaceMinimumTop),
  );
  final isAhead = usual.gap > Decimal.zero;
  return OverviewPaceAvailable(
    gap: formatMoney(usual.gap.abs()),
    direction: isAhead
        ? OverviewPaceDirection.ahead
        : OverviewPaceDirection.behind,
    summary:
        '${formatMoney(pace.spentSoFar)}$_summarySpentInfix'
        '${formatDayMonthLong(pace.today)}$_summaryUsualInfix'
        '${formatMoney(usual.usualByToday)}$_summaryEnd',
    monthLabel: formatMonthName(pace.month),
    chart: chart,
  );
}
