import 'package:analysis/analysis_query.dart';
import 'package:analysis/entry_record.dart';
import 'package:analysis/scope.dart';
import 'package:analysis/summaries/recent.dart';
import 'package:domain/domain.dart';

class RecentQuery extends DatedLedgerQuery<List<EntryRecord>> {
  RecentQuery({this.limit = defaultRecentLimit, Set<String>? sourceIDs})
    : sourceIDs = normalizedScope(sourceIDs);

  final int limit;

  final Set<String>? sourceIDs;

  @override
  List<EntryRecord> evaluate(LedgerView ledger, DateTime today) {
    return recentEntries(
      ledger: ledger,
      today: today,
      limit: limit,
      sourceIDs: sourceIDs,
    );
  }

  @override
  List<Object?> get props => [limit, sourceIDs];
}
