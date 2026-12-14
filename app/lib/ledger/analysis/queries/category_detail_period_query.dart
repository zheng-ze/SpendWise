import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail_scope.dart';
import 'package:spendwise/ledger/analysis/queries/category_detail_query.dart';

class CategoryDetailPeriodQuery
    extends CategoryDetailQuery<CategoryDetailPeriod> {
  CategoryDetailPeriodQuery({
    required super.mainID,
    required super.kind,
    required super.scope,
    required DateTime period,
    required super.mode,
  }) : period = categoryDetailWindow(period, mode).start;

  final DateTime period;

  @override
  CategoryDetailPeriod evaluate(ItemsInput input) {
    final resolved = resolveScope(input.ledger);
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
