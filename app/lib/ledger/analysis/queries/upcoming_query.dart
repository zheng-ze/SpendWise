import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/scope.dart';
import 'package:spendwise/ledger/analysis/summaries/upcoming.dart';

const _defaultUpcomingDays = 42;

class UpcomingQuery extends DatedLedgerQuery<List<UpcomingItem>> {
  UpcomingQuery({DateRange? window, Set<String>? sourceIDs})
    : window = window == null ? null : canonicalWindow(window),
      sourceIDs = normalizedScope(sourceIDs);

  final DateRange? window;

  final Set<String>? sourceIDs;

  @override
  List<UpcomingItem> evaluate(LedgerView ledger, DateTime today) {
    final resolved =
        window ??
        DateRange(today, today.add(const Duration(days: _defaultUpcomingDays)));
    return upcomingItems(
      ledger: ledger,
      today: today,
      window: resolved,
      sourceIDs: sourceIDs,
    );
  }

  @override
  List<Object?> get props => [window, sourceIDs];
}
