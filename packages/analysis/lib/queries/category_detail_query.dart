import 'package:analysis/analysis_query.dart';
import 'package:analysis/breakdowns/analysis_category_scope.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/category_detail/category_detail_scope.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart' show protected;

abstract class CategoryDetailQuery<T> extends ItemsQuery<T> {
  CategoryDetailQuery({
    required String mainID,
    required this.kind,
    required this.scope,
    required this.mode,
  }) : mainID = normalizedID(mainID);

  final String mainID;

  final CategoryKind kind;

  final AnalysisCategoryScope scope;

  final AnalysisPeriodMode mode;

  @protected
  List<Object?> get baseProps => [mainID, kind, scope, mode];

  CategoryDetailScope resolveScope(LedgerView ledger) {
    return CategoryDetailScope(state: ledger, mainID: mainID, scope: scope);
  }
}
