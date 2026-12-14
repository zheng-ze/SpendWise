import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/week_so_far.dart';

class WeekSoFarQuery extends ItemsQuery<WeekSoFar> {
  const WeekSoFarQuery();

  @override
  WeekSoFar evaluate(ItemsInput input) {
    return weekSoFar(
      items: input.items,
      firstRecordMonth: firstRecordMonth(input.ledger),
      today: input.today,
      rules: input.rules,
    );
  }

  @override
  List<Object?> get props => [];
}
