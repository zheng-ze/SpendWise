import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/fixed_vs_flexible.dart';

class FixedVsFlexibleQuery extends ItemsQuery<FixedVsFlexible> {
  FixedVsFlexibleQuery({required DateTime endMonth})
    : endMonth = monthWindow(endMonth).start;

  final DateTime endMonth;

  @override
  FixedVsFlexible evaluate(ItemsInput input) {
    return fixedVsFlexible(
      items: input.items,
      state: input.ledger,
      endMonth: endMonth,
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [endMonth];
}
