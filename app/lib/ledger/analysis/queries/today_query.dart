import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/today_summary.dart';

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

  @override
  List<Object?> get props => [];
}
