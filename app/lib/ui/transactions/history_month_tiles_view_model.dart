import 'dart:async';

import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/queries/biggest_entries_query.dart';
import 'package:analysis/queries/by_account_query.dart';
import 'package:analysis/summaries/biggest_entries.dart';
import 'package:analysis/summaries/by_account.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/transactions/daily_list/entry_row_labels.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_view_state.dart';

const _maximumBiggestRows = 3;

const _hiddenState = HistoryMonthTilesViewState(
  body: HistoryMonthTilesHidden(),
);
const _pendingState = HistoryMonthTilesViewState(
  body: HistoryMonthTilesShown(
    biggest: SectionLoading<List<BiggestEntryRow>>(),
    byAccount: SectionLoading<List<AccountActivityRow>>(),
  ),
);

abstract class HistoryMonthTilesViewModel {
  void retry();
}

class HistoryMonthTilesNotifier
    extends AsyncNotifier<HistoryMonthTilesViewState>
    with LedgerBackedNotifier<HistoryMonthTilesViewState>
    implements HistoryMonthTilesViewModel {
  new(this.key);

  final HistoryMonthTilesKey key;

  @override
  HistoryMonthTilesViewState build() {
    final queries = ref.watch(analysisQueriesProvider);
    final currentLedger = ref.watch(ledgerReadsProvider);
    if (queries == null || currentLedger == null) return _pendingState;

    final revision = currentLedger.revision;
    final window = monthWindow(key.month);
    final biggest = queries.read(BiggestEntriesQuery(window: window));
    final accounts = queries.read(ByAccountQuery(window: window));
    if (_provesNoSpending(biggest, accounts, revision)) return _hiddenState;

    final ledgerState = currentLedger.state;
    return HistoryMonthTilesViewState(
      body: HistoryMonthTilesShown(
        biggest: sectionStateOf(
          biggest,
          revision,
          (entries) => biggestEntryRows(entries, ledgerState),
        ),
        byAccount: sectionStateOf(
          accounts,
          revision,
          accountActivityRows,
          isValid: (value) => value.window == window,
        ),
      ),
    );
  }

  @override
  void retry() {
    if (!ref.mounted) return;
    unawaited(ref.read(analysisQueriesProvider)?.retry());
  }
}

final AsyncNotifierProviderFamily<
  HistoryMonthTilesNotifier,
  HistoryMonthTilesViewState,
  HistoryMonthTilesKey
>
historyMonthTilesViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<
      HistoryMonthTilesNotifier,
      HistoryMonthTilesViewState,
      HistoryMonthTilesKey
    >(HistoryMonthTilesNotifier.new, retry: (_, _) => null);

bool _provesNoSpending(
  AnalysisQueryResult<List<BiggestEntry>> biggest,
  AnalysisQueryResult<ByAccount> accounts,
  int revision,
) {
  final biggestEmpty = biggest.readyValueAt(revision)?.isEmpty ?? false;
  final noSpent = accounts.readyValueAt(revision)?.totalSpent == Decimal.zero;
  return biggestEmpty || noSpent;
}

List<BiggestEntryRow> biggestEntryRows(
  List<BiggestEntry> entries,
  LedgerView ledger,
) {
  return List.unmodifiable(
    entries.take(_maximumBiggestRows).map((entry) {
      return _biggestEntryRow(entry, ledger);
    }),
  );
}

BiggestEntryRow _biggestEntryRow(BiggestEntry biggest, LedgerView ledger) {
  final entry = biggest.record.entry;
  final row = transactionRow(entry, ledger);
  final labels = entryRowLabels(entry, row);
  return BiggestEntryRow(
    entryId: entry.id,
    date: entry.date,
    title: labels.title,
    caption: labels.caption,
    amount: biggest.amount,
  );
}

List<AccountActivityRow> accountActivityRows(ByAccount byAccount) {
  return List.unmodifiable(
    byAccount.accounts.map((activity) {
      return AccountActivityRow(
        accountID: activity.account.id,
        name: activity.account.name,
        spent: activity.spent,
        income: activity.income,
        sharePercent: activity.spendingSharePercent ?? Decimal.zero,
      );
    }),
  );
}
