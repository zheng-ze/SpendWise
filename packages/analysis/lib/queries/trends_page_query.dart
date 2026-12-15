import 'package:analysis/analysis_query.dart';
import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/summaries/trends_page.dart';
import 'package:analysis/trends/trends_intent.dart';

class TrendsPageQuery extends ItemsQuery<TrendsPage> {
  const TrendsPageQuery({required this.intent, required this.level});

  final TrendsIntent intent;

  final BreakdownLevel level;

  @override
  TrendsPage evaluate(ItemsInput input) {
    return trendsPage(
      items: input.items,
      state: input.ledger,
      intent: intent,
      level: level,
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [intent, level];
}
