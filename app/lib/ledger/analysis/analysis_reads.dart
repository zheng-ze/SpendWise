import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/breakdowns/analysis_category_scope.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart';
import 'package:spendwise/ledger/analysis/breakdowns/compared_with_usual.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_detail.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail.dart';
import 'package:spendwise/ledger/analysis/entry_record.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';
import 'package:spendwise/ledger/analysis/insights/matched_day_insights.dart';
import 'package:spendwise/ledger/analysis/search.dart';
import 'package:spendwise/ledger/analysis/summaries/biggest_entries.dart';
import 'package:spendwise/ledger/analysis/summaries/by_account.dart';
import 'package:spendwise/ledger/analysis/summaries/calendar.dart';
import 'package:spendwise/ledger/analysis/summaries/day_of_week_pattern.dart';
import 'package:spendwise/ledger/analysis/summaries/fixed_vs_flexible.dart';
import 'package:spendwise/ledger/analysis/summaries/month_pace.dart';
import 'package:spendwise/ledger/analysis/summaries/month_spread.dart';
import 'package:spendwise/ledger/analysis/summaries/payable_cards.dart';
import 'package:spendwise/ledger/analysis/summaries/period_summary.dart';
import 'package:spendwise/ledger/analysis/summaries/register.dart';
import 'package:spendwise/ledger/analysis/summaries/savings_rate.dart';
import 'package:spendwise/ledger/analysis/summaries/today_summary.dart';
import 'package:spendwise/ledger/analysis/summaries/trends_period.dart';
import 'package:spendwise/ledger/analysis/summaries/upcoming.dart';
import 'package:spendwise/ledger/analysis/summaries/week_so_far.dart';
import 'package:spendwise/ledger/analysis/summaries/weeks.dart';
import 'package:spendwise/ledger/analysis/summaries/year_spread.dart';

/// Entries and period totals behind History, Overview and Money lists.
abstract interface class HistoryReads {
  AnalysisQueryResult<List<RegisterDay>> readRegisterDays({
    required DateRange window,
    Set<String>? sourceIDs,
    EntryKind? kind,
  });

  AnalysisQueryResult<List<BiggestEntry>> readBiggestEntries({
    required DateRange window,
  });

  AnalysisQueryResult<ByAccount> readByAccount({required DateRange window});

  AnalysisQueryResult<List<EntryRecord>> readRecent({
    int limit = 4,
    Set<String>? sourceIDs,
  });

  AnalysisQueryResult<List<SearchMonth>> readSearch({
    required String query,
    DateRange? window,
    Set<String>? sourceIDs,
    EntryKind? kind,
  });

  AnalysisQueryResult<List<CalendarDay>> readCalendarDays({
    required DateRange window,
    Set<String>? sourceIDs,
  });

  AnalysisQueryResult<TodaySummary> readToday();

  AnalysisQueryResult<PeriodSummary> readPeriod({
    required DateRange window,
    Set<String>? sourceIDs,
  });

  AnalysisQueryResult<List<WeekTotal>> readWeeks({
    required DateRange window,
    Set<String>? sourceIDs,
  });
}

/// Forward-looking money: upcoming items, cards, safe to spend, plans and net worth.
abstract interface class OutlookReads {
  AnalysisQueryResult<List<UpcomingItem>> readUpcoming({
    DateRange? window,
    Set<String>? sourceIDs,
  });

  AnalysisQueryResult<CardStatement?> readCardStatement({
    required String accountID,
  });

  AnalysisQueryResult<List<PayableCard>> readPayableCards();

  AnalysisQueryResult<SafeToSpend> readSafeToSpend();

  AnalysisQueryResult<PlansCashFlow> readPlansCashFlow();

  AnalysisQueryResult<NetWorthSeries> readNetWorthSeries();

  AnalysisQueryResult<Subscriptions> readSubscriptions();
}

/// Spreads, breakdowns and category detail behind Trends.
abstract interface class TrendsReads {
  AnalysisQueryResult<DateTime?> readFirstRecordMonth();

  AnalysisQueryResult<PeriodCompletenessResult> readMonthCompleteness({
    required DateTime month,
  });

  AnalysisQueryResult<PeriodCompletenessResult> readWeekCompleteness({
    required DateTime containingDay,
  });

  AnalysisQueryResult<MonthSpread> readMonthSpread({
    required DateTime endMonth,
    required CategoryKind kind,
  });

  AnalysisQueryResult<SavingsRate> readSavingsRate({
    required DateTime endMonth,
  });

  AnalysisQueryResult<FixedVsFlexible> readFixedVsFlexible({
    required DateTime endMonth,
  });

  AnalysisQueryResult<DayOfWeekPattern> readDayOfWeekPattern({
    required DateTime endMonth,
  });

  AnalysisQueryResult<YearSpread> readYearSpread({
    required int endYear,
    required CategoryKind kind,
  });

  AnalysisQueryResult<TrendsPeriod> readTrendsPeriod({
    required DateTime endPeriod,
    required AnalysisPeriodMode mode,
    required CategoryKind kind,
    required BreakdownLevel level,
  });

  AnalysisQueryResult<PeriodBreakdown> readCategoryBreakdown({
    required DateTime period,
    required AnalysisPeriodMode mode,
    required CategoryKind kind,
    required BreakdownLevel level,
  });

  AnalysisQueryResult<ScopedTrend> readScopedTrend({
    required DateTime period,
    required AnalysisPeriodMode mode,
    required CategoryKind kind,
    required String? mainBucketID,
    required AnalysisCategoryScope scope,
  });

  AnalysisQueryResult<CategoryDetailPeriod> readCategoryDetailPeriod({
    required String mainID,
    required CategoryKind kind,
    required AnalysisCategoryScope scope,
    required DateTime period,
    required AnalysisPeriodMode mode,
  });

  AnalysisQueryResult<CategoryDetailSpread> readCategoryDetailSpread({
    required String mainID,
    required CategoryKind kind,
    required AnalysisCategoryScope scope,
    required DateTime endPeriod,
    required AnalysisPeriodMode mode,
    required DateTime? selectedPeriod,
  });

  AnalysisQueryResult<ComparedWithUsual> readComparedWithUsual({
    required DateTime month,
    required CategoryKind kind,
  });

  AnalysisQueryResult<MatchedDayInsights> readCategoryMovers();
}

/// Short comparisons against the usual pattern.
abstract interface class InsightReads {
  AnalysisQueryResult<MatchedDayInsights> readMatchedDayInsights();

  AnalysisQueryResult<WeekSoFar> readWeekSoFar();

  AnalysisQueryResult<MonthPace> readMonthPace();
}

/// Budget overview, forecasts and detail.
abstract interface class BudgetReads {
  AnalysisQueryResult<BudgetsOverview> readBudgets({required DateTime month});

  AnalysisQueryResult<BudgetForecasts> readBudgetForecasts();

  AnalysisQueryResult<BudgetDetail> readBudgetDetail({
    required String budgetID,
    required DateTime displayedYear,
    required DateTime selectedMonth,
  });
}

abstract interface class AnalysisReads
    implements
        HistoryReads,
        OutlookReads,
        TrendsReads,
        InsightReads,
        BudgetReads {
  Future<void> retry();
}
