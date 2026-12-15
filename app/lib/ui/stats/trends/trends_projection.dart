import 'package:analysis/analysis_reads.dart';
import 'package:analysis/breakdowns/category_breakdown.dart' as analysis;
import 'package:analysis/queries/trends_page_query.dart';
import 'package:analysis/summaries/trends_page.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:spendwise/settings/display_preferences.dart' as settings;
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';
import 'package:spendwise/ui/stats/trends/trends_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_month_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles_projection.dart';
import 'package:spendwise/ui/stats/trends/trends_year_mapping.dart';

// MARK: - Projection
SectionState<TrendsBody> projectTrends({
  required AnalysisReads queries,
  required TrendsIntent intent,
  required DateTime today,
  required int ledgerRevision,
  required Map<String, TrendsCategory> categories,
  required TrendsBreakdownPreferences preferences,
}) {
  final read = queries.read(
    TrendsPageQuery(
      intent: intent,
      level: analysisBreakdownLevel(preferences.level),
    ),
  );
  final unready = unreadySectionOf<TrendsBody>([read], ledgerRevision);
  if (unready != null) return unready;
  final page = read.value as TrendsPage;
  if (page.today != today) return const SectionLoading();
  TrendsTiles readTiles() => projectTrendsTiles(
    queries: queries,
    endMonth: trendsTilesEndMonth(
      mode: intent.mode,
      selected: page.basis.selected,
      currentMonth: page.currentMonth,
    ),
    revision: ledgerRevision,
    categories: categories,
    today: today,
  );
  final mapping = TrendsMapping(
    page: page,
    intent: intent,
    categories: categories,
    preferences: preferences,
    revision: ledgerRevision,
    readTiles: readTiles,
  );
  return switch (page) {
    MonthTrendsPage() => mapMonthPage(mapping, page),
    YearTrendsPage() => mapYearPage(mapping, page),
  };
}

analysis.BreakdownLevel analysisBreakdownLevel(settings.BreakdownLevel level) {
  return switch (level) {
    settings.BreakdownLevel.categories => analysis.BreakdownLevel.categories,
    settings.BreakdownLevel.subcategories =>
      analysis.BreakdownLevel.subcategories,
  };
}
