import 'dart:async';

import 'package:analysis/queries/search_query.dart';
import 'package:analysis/search.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/transactions/daily_list/entry_row_labels.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';
import 'package:spendwise/ui/transactions/search/history_search_view_state.dart';

abstract class HistorySearchViewModel {
  void retry();
}

class HistorySearchNotifier
    extends AsyncNotifier<SectionState<List<HistorySearchMonthGroup>>>
    implements HistorySearchViewModel {
  new(this.query);

  final String query;

  @override
  SectionState<List<HistorySearchMonthGroup>> build() {
    final queries = ref.watch(analysisQueriesProvider);
    final ledger = ref.watch(ledgerReadsProvider);
    if (queries == null || ledger == null) return const SectionLoading();

    final result = queries.read(SearchQuery(query: query.trim()));
    return sectionStateOf(
      result,
      ledger.revision,
      (months) => searchMonthGroups(months, ledger.state),
    );
  }

  @override
  void retry() {
    if (!ref.mounted) return;
    unawaited(ref.read(analysisQueriesProvider)?.retry());
  }
}

final AsyncNotifierProviderFamily<
  HistorySearchNotifier,
  SectionState<List<HistorySearchMonthGroup>>,
  String
>
historySearchViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<
      HistorySearchNotifier,
      SectionState<List<HistorySearchMonthGroup>>,
      String
    >(HistorySearchNotifier.new, retry: (_, _) => null);

List<HistorySearchMonthGroup> searchMonthGroups(
  List<SearchMonth> months,
  LedgerView ledger,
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

HistorySearchRow _searchRow(Entry entry, LedgerView ledger) {
  final row = transactionRow(entry, ledger);
  final labels = entryRowLabels(entry, row);
  return HistorySearchRow(
    entryId: entry.id,
    title: labels.title,
    caption: labels.caption,
    amount: row.amount,
    amountKind: row.amountKind,
  );
}
