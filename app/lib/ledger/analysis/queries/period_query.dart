import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/scope.dart';
import 'package:spendwise/ledger/analysis/summaries/period_summary.dart';

class PeriodQuery extends ItemsQuery<PeriodSummary> {
  PeriodQuery({required DateRange window, Set<String>? sourceIDs})
    : window = canonicalWindow(window),
      sourceIDs = normalizedScope(sourceIDs);

  final DateRange window;

  final Set<String>? sourceIDs;

  @override
  PeriodSummary evaluate(ItemsInput input) {
    return periodSummary(
      ledger: input.ledger,
      items: input.items,
      window: window,
      sourceIDs: sourceIDs,
    );
  }

  @override
  List<Object?> get props => [window, sourceIDs];
}
