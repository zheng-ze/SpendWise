import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/breakdowns/analysis_category_scope.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail_scope.dart';

class CategoryDetailPeriodQuery extends ItemsQuery<CategoryDetailPeriod> {
  CategoryDetailPeriodQuery({
    required String mainID,
    required this.kind,
    required this.scope,
    required DateTime period,
    required this.mode,
  }) : mainID = normalizedID(mainID),
       period = categoryDetailWindow(period, mode).start;

  final String mainID;

  final CategoryKind kind;

  final AnalysisCategoryScope scope;

  final DateTime period;

  final AnalysisPeriodMode mode;

  @override
  CategoryDetailPeriod evaluate(ItemsInput input) {
    final resolved = CategoryDetailScope(
      state: input.ledger,
      mainID: mainID,
      scope: scope,
    );
    return categoryDetailPeriod(
      state: input.ledger,
      items: input.items,
      mainID: resolved.mainID,
      kind: kind,
      scope: resolved.scope,
      period: period,
      mode: mode,
    );
  }

  @override
  List<Object?> get props => [mainID, kind, scope, period, mode];
}
