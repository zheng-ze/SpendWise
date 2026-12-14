import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/week_so_far.dart';

class WeekSoFarQuery extends ItemsQuery<WeekSoFar> {
  const WeekSoFarQuery();

  @override
  WeekSoFar evaluate(ItemsInput input) {
    return weekSoFar(
      items: input.items,
      firstRecordMonth: input.firstRecord,
      today: input.today,
      rules: input.rules,
    );
  }
}
