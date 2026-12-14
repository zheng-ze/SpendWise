import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_reads.dart';
import 'package:spendwise/ledger/analysis/summaries/day_of_week_pattern.dart';
import 'package:spendwise/ledger/analysis/summaries/fixed_vs_flexible.dart';
import 'package:spendwise/ledger/analysis/summaries/savings_rate.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';
import 'package:spendwise/ui/stats/trends/trends_day_of_week_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_fixed_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_intent.dart';
import 'package:spendwise/ui/stats/trends/trends_movers_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_savings_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

const _monthsPerYear = 12;
const _lastMonthOfYearOffset = 11;
const _windowMonthsBack = _monthsPerYear - 1;

// MARK: - End month
DateTime trendsTilesEndMonth({
  required TrendsMode mode,
  required int selected,
  required int currentMonth,
}) {
  switch (mode) {
    case TrendsMode.month:
      return monthStartOf(selected);
    case TrendsMode.year:
      final decemberSerial = selected * _monthsPerYear + _lastMonthOfYearOffset;
      return monthStartOf(
        decemberSerial < currentMonth ? decemberSerial : currentMonth,
      );
  }
}

// MARK: - Projection
TrendsTiles projectTrendsTiles({
  required TrendsReads queries,
  required DateTime endMonth,
  required int revision,
  required Map<String, TrendsCategory> categories,
  required DateTime today,
}) {
  final requested = monthStartOf(monthSerial(endMonth));
  return TrendsTiles(
    categoryMovers: sectionStateOf(
      queries.readCategoryMovers(),
      revision,
      (insights) => mapCategoryMovers(insights, categories: categories),
    ),
    fixedVsFlexible: sectionStateOf<FixedVsFlexible, TrendsFixedVsFlexible>(
      queries.readFixedVsFlexible(endMonth: requested),
      revision,
      mapFixedVsFlexible,
      isValid: (read) => read.endMonth == requested,
    ),
    savingsRate: sectionStateOf<SavingsRate, TrendsSavingsRate>(
      queries.readSavingsRate(endMonth: requested),
      revision,
      (read) => mapSavingsRate(read, today: today),
      isValid: (read) =>
          read.endMonth == requested && read.months.length == _monthsPerYear,
    ),
    dayOfWeek: sectionStateOf<DayOfWeekPattern, TrendsDayOfWeek>(
      queries.readDayOfWeekPattern(endMonth: requested),
      revision,
      mapDayOfWeekPattern,
      isValid: (read) => read.window == _twelveMonthWindow(requested),
    ),
  );
}

DateRange _twelveMonthWindow(DateTime requested) {
  final serial = monthSerial(requested);
  return DateRange(
    monthStartOf(serial - _windowMonthsBack),
    monthStartOf(serial + 1),
  );
}
