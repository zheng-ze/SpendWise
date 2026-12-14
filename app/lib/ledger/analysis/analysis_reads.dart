import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/breakdowns/analysis_category_scope.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart';
import 'package:spendwise/ledger/analysis/breakdowns/compared_with_usual.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_detail.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';
import 'package:spendwise/ledger/analysis/insights/matched_day_insights.dart';
import 'package:spendwise/ledger/analysis/summaries/day_of_week_pattern.dart';
import 'package:spendwise/ledger/analysis/summaries/fixed_vs_flexible.dart';
import 'package:spendwise/ledger/analysis/summaries/month_pace.dart';
import 'package:spendwise/ledger/analysis/summaries/month_spread.dart';
import 'package:spendwise/ledger/analysis/summaries/payable_cards.dart';
import 'package:spendwise/ledger/analysis/summaries/savings_rate.dart';
import 'package:spendwise/ledger/analysis/summaries/trends_period.dart';
import 'package:spendwise/ledger/analysis/summaries/upcoming.dart';
import 'package:spendwise/ledger/analysis/summaries/week_so_far.dart';
import 'package:spendwise/ledger/analysis/summaries/year_spread.dart';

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

abstract interface class InsightReads {
  AnalysisQueryResult<MatchedDayInsights> readMatchedDayInsights();

  AnalysisQueryResult<WeekSoFar> readWeekSoFar();

  AnalysisQueryResult<MonthPace> readMonthPace();
}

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
    implements OutlookReads, TrendsReads, InsightReads, BudgetReads {
  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query);

  Future<void> retry();
}
