import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/month_pace.dart';

class MonthPaceQuery extends ItemsQuery<MonthPace> {
  const MonthPaceQuery();

  @override
  MonthPace evaluate(ItemsInput input) {
    return monthPace(
      items: input.items,
      firstRecordMonth: input.firstRecord,
      today: input.today,
    );
  }
}
