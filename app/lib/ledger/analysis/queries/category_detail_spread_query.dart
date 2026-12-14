import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/breakdowns/analysis_category_scope.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail_scope.dart';

class CategoryDetailSpreadQuery extends ItemsQuery<CategoryDetailSpread> {
  CategoryDetailSpreadQuery({
    required String mainID,
    required this.kind,
    required this.scope,
    required DateTime endPeriod,
    required this.mode,
    required DateTime? selectedPeriod,
  }) : mainID = normalizedID(mainID),
       endPeriod = categoryDetailWindow(endPeriod, mode).start,
       selectedPeriod = selectedPeriod == null
           ? null
           : categoryDetailWindow(selectedPeriod, mode).start;

  final String mainID;

  final CategoryKind kind;

  final AnalysisCategoryScope scope;

  final DateTime endPeriod;

  final AnalysisPeriodMode mode;

  final DateTime? selectedPeriod;

  @override
  CategoryDetailSpread evaluate(ItemsInput input) {
    final resolved = CategoryDetailScope(
      state: input.ledger,
      mainID: mainID,
      scope: scope,
    );
    return categoryDetailSpread(
      state: input.ledger,
      items: input.items,
      mainID: resolved.mainID,
      kind: kind,
      scope: resolved.scope,
      endPeriod: endPeriod,
      mode: mode,
      selectedPeriod: selectedPeriod,
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [
    mainID,
    kind,
    scope,
    endPeriod,
    mode,
    selectedPeriod,
  ];
}
