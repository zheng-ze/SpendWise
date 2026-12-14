import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/entry_record.dart';
import 'package:spendwise/ledger/analysis/scope.dart';
import 'package:spendwise/ledger/analysis/summaries/recent.dart';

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
