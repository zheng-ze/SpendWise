import 'package:analysis/analysis_query.dart';
import 'package:analysis/summaries/today_summary.dart';

class TodayQuery extends ItemsQuery<TodaySummary> {
  const TodayQuery();

  @override
  TodaySummary evaluate(ItemsInput input) {
    return todaySummary(
      ledger: input.ledger,
      items: input.items,
      today: input.today,
    );
  }
}
