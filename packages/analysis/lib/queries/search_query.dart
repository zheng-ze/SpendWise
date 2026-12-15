import 'package:analysis/analysis_query.dart';
import 'package:analysis/scope.dart';
import 'package:analysis/search.dart';
import 'package:domain/domain.dart';

class SearchQuery extends LedgerQuery<List<SearchMonth>> {
  SearchQuery({
    required String query,
    DateRange? window,
    Set<String>? sourceIDs,
    this.kind,
  }) : query = query.trim().toLowerCase(),
       window = window == null ? null : canonicalWindow(window),
       sourceIDs = normalizedScope(sourceIDs);

  final String query;

  final DateRange? window;

  final Set<String>? sourceIDs;

  final EntryKind? kind;

  @override
  List<SearchMonth> evaluate(LedgerView ledger) {
    return searchEntries(
      ledger: ledger,
      query: query,
      window: window,
      sourceIDs: sourceIDs,
      kind: kind,
    );
  }

  @override
  List<Object?> get props => [query, window, sourceIDs, kind];
}
