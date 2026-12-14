import 'package:analysis/analysis_query.dart';
import 'package:analysis/scope.dart';
import 'package:analysis/summaries/weeks.dart';
import 'package:domain/domain.dart';

class WeeksQuery extends ItemsQuery<List<WeekTotal>> {
  WeeksQuery({required DateRange window, Set<String>? sourceIDs})
    : window = canonicalWindow(window),
      sourceIDs = normalizedScope(sourceIDs);

  final DateRange window;

  final Set<String>? sourceIDs;

  @override
  List<WeekTotal> evaluate(ItemsInput input) {
    return weekTotals(
      ledger: input.ledger,
      items: input.items,
      window: window,
      sourceIDs: sourceIDs,
    );
  }

  @override
  List<Object?> get props => [window, sourceIDs];
}
