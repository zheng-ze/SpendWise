import 'package:analysis/analysis_reads.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/queries/category_movers_query.dart';
import 'package:analysis/queries/day_of_week_pattern_query.dart';
import 'package:analysis/queries/fixed_vs_flexible_query.dart';
import 'package:analysis/queries/savings_rate_query.dart';
import 'package:analysis/summaries/day_of_week_pattern.dart';
import 'package:analysis/summaries/fixed_vs_flexible.dart';
import 'package:analysis/summaries/savings_rate.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';
import 'package:spendwise/ui/stats/trends/trends_day_of_week_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_fixed_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_movers_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_savings_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

const _monthsPerYear = 12;
const _lastMonthOfYearOffset = 11;
const _windowMonthsBack = _monthsPerYear - 1;

// MARK: - End month
DateTime trendsTilesEndMonth({
  required AnalysisPeriodMode mode,
  required int selected,
  required int currentMonth,
}) {
  switch (mode) {
    case AnalysisPeriodMode.month:
      return monthStartOf(selected);
    case AnalysisPeriodMode.year:
      final decemberSerial = selected * _monthsPerYear + _lastMonthOfYearOffset;
      return monthStartOf(
        decemberSerial < currentMonth ? decemberSerial : currentMonth,
      );
  }
}

// MARK: - Projection
TrendsTiles projectTrendsTiles({
  required AnalysisReads queries,
  required DateTime endMonth,
  required int revision,
  required Map<String, TrendsCategory> categories,
  required DateTime today,
}) {
  final requested = monthStartOf(monthSerial(endMonth));
  return TrendsTiles(
    categoryMovers: sectionStateOf(
      queries.read(const CategoryMoversQuery()),
      revision,
      (insights) => mapCategoryMovers(insights, categories: categories),
    ),
    fixedVsFlexible: sectionStateOf<FixedVsFlexible, TrendsFixedVsFlexible>(
      queries.read(FixedVsFlexibleQuery(endMonth: requested)),
      revision,
      mapFixedVsFlexible,
      isValid: (read) => read.endMonth == requested,
    ),
    savingsRate: sectionStateOf<SavingsRate, TrendsSavingsRate>(
      queries.read(SavingsRateQuery(endMonth: requested)),
      revision,
      (read) => mapSavingsRate(read, today: today),
      isValid: (read) =>
          read.endMonth == requested && read.months.length == _monthsPerYear,
    ),
    dayOfWeek: sectionStateOf<DayOfWeekPattern, TrendsDayOfWeek>(
      queries.read(DayOfWeekPatternQuery(endMonth: requested)),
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
