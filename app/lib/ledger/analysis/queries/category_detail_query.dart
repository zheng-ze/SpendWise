import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show protected;
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/breakdowns/analysis_category_scope.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail_scope.dart';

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
