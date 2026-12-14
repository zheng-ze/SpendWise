import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail_scope.dart';
import 'package:spendwise/ledger/analysis/queries/category_detail_query.dart';

class CategoryDetailSpreadQuery
    extends CategoryDetailQuery<CategoryDetailSpread> {
  CategoryDetailSpreadQuery({
    required super.mainID,
    required super.kind,
    required super.scope,
    required DateTime endPeriod,
    required super.mode,
    required DateTime? selectedPeriod,
  }) : endPeriod = categoryDetailWindow(endPeriod, mode).start,
       selectedPeriod = selectedPeriod == null
           ? null
           : categoryDetailWindow(selectedPeriod, mode).start;

  final DateTime endPeriod;

  final DateTime? selectedPeriod;

  @override
  CategoryDetailSpread evaluate(ItemsInput input) {
    final resolved = resolveScope(input.ledger);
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
