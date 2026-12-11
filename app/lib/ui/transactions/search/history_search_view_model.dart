import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/search.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';
import 'package:spendwise/ui/transactions/search/history_search_view_state.dart';

const _captionSeparator = ' / ';

abstract class HistorySearchViewModel {
  void retry();
}

class HistorySearchNotifier extends AsyncNotifier<HistorySearchViewState>
    implements HistorySearchViewModel {
  HistorySearchNotifier(this.query);

  final String query;

  @override
  HistorySearchViewState build() {
    final queries = ref.watch(analysisQueriesProvider);
    final session = ref.watch(ledgerSessionProvider);
    if (queries == null || session == null) return const HistorySearchPending();

    final result = queries.readSearch(query: query.trim());
    if (result.state == AnalysisQueryState.failed) {
      return const HistorySearchFailed();
    }
    final months = result.value;
    final ledger = session.ledger;
    final isCurrent =
        result.state == AnalysisQueryState.ready &&
        months != null &&
        result.sourceRevision == ledger.revision;
    if (!isCurrent) return const HistorySearchPending();
    return HistorySearchReady(searchMonthGroups(months, ledger.state));
  }

  @override
  void retry() {
    if (!ref.mounted) return;
    ref.read(analysisQueriesProvider)?.retry();
  }
}

final historySearchViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<HistorySearchNotifier, HistorySearchViewState, String>(
      HistorySearchNotifier.new,
      retry: (_, _) => null,
    );

List<HistorySearchMonthGroup> searchMonthGroups(
  List<SearchMonth> months,
  LedgerState ledger,
) {
  return List.unmodifiable(
    months.map((month) {
      return HistorySearchMonthGroup(
        monthLabel: formatMonthLabel(
          DateTime.utc(month.month.year, month.month.month),
        ),
        rows: [
          for (final record in month.matches) _searchRow(record.entry, ledger),
        ],
        income: month.income,
        expense: month.expense,
        net: month.net,
      );
    }),
  );
}

HistorySearchRow _searchRow(Entry entry, LedgerState ledger) {
  final row = transactionRow(entry, ledger);
  final hasName = entry.name.isNotEmpty;
  return HistorySearchRow(
    entryId: entry.id,
    title: hasName ? entry.name : row.title,
    caption: hasName
        ? '${row.title}$_captionSeparator${row.accountLine}'
        : row.accountLine,
    amount: row.amount,
    amountKind: row.amountKind,
  );
}
