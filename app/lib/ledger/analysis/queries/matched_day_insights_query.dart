import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/insights/matched_day_insights.dart';

class MatchedDayInsightsQuery extends ItemsQuery<MatchedDayInsights> {
  const MatchedDayInsightsQuery();

  @override
  MatchedDayInsights evaluate(ItemsInput input) {
    return matchedDayInsights(
      items: input.items,
      state: input.ledger,
      firstRecordMonth: firstRecordMonth(input.ledger),
      today: input.today,
      rules: input.rules,
    );
  }

  @override
  List<Object?> get props => [];
}
