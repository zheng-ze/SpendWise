import 'dart:math' as math;

import 'package:analysis/summaries/month_pace.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/format/chart_value.dart';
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

class OverviewPaceHistoryNeeded extends OverviewPaceVsUsual with Equatable {
  const OverviewPaceHistoryNeeded();

  @override
  List<Object?> get props => [];
}

class OverviewPaceAvailable extends OverviewPaceVsUsual with Equatable {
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
  List<Object?> get props => [gap, direction, summary, monthLabel, chart];
}

class OverviewPaceChart extends Equatable {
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
  List<Object?> get props => [
    daysInMonth,
    todayDay,
    spent,
    usualStart,
    usualEnd,
    maxY,
  ];
}

// MARK: - Pace vs usual
OverviewPaceVsUsual overviewPaceVsUsual(MonthPace pace) {
  final usual = pace.usual;
  if (usual == null) return const OverviewPaceHistoryNeeded();
  final usualMonth = chartValue(usual.usualMonth);
  final spentSoFar = chartValue(pace.spentSoFar);
  final chart = OverviewPaceChart(
    daysInMonth: pace.daysInMonth,
    todayDay: pace.today.day,
    spent: [for (final day in pace.cumulativeSpend) chartValue(day.cumulative)],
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
