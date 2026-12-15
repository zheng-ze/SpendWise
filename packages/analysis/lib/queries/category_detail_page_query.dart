import 'package:analysis/analysis_query.dart';
import 'package:analysis/breakdowns/analysis_category_scope.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/category_detail/category_detail_page.dart';
import 'package:analysis/category_detail/category_detail_scope.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';

class CategoryDetailPageQuery extends ItemsQuery<CategoryDetailPage> {
  CategoryDetailPageQuery({
    required String mainID,
    required this.scope,
    required DateTime period,
    required this.periodMode,
    required this.trend,
  }) : mainID = normalizedID(mainID),
       period = periodAnchor(period, periodMode);

  final String mainID;

  final AnalysisCategoryScope scope;

  /// The incoming period, which the trend never moves.
  final DateTime period;

  final AnalysisPeriodMode periodMode;

  final TrendsIntent trend;

  @override
  CategoryDetailPage evaluate(ItemsInput input) {
    return categoryDetailPage(
      state: input.ledger,
      items: input.items,
      mainID: mainID,
      scope: scope,
      period: period,
      periodMode: periodMode,
      trend: trend,
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [mainID, scope, period, periodMode, trend];
}
