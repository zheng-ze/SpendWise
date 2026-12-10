import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/summaries/biggest_entries.dart';
import 'package:spendwise/ledger/analysis/summaries/by_account.dart';
import 'package:spendwise/ui/common/base/ledger_backed_notifier.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_view_state.dart';

const _maximumBiggestRows = 3;
const _captionSeparator = ' / ';

const _hiddenState = HistoryMonthTilesViewState(
  body: HistoryMonthTilesHidden(),
);
const _pendingState = HistoryMonthTilesViewState(
  body: HistoryMonthTilesShown(
    biggest: HistoryTilePending<List<BiggestEntryRow>>(),
    byAccount: HistoryTilePending<List<AccountActivityRow>>(),
  ),
);

abstract class HistoryMonthTilesViewModel {
  void retry();
}

class HistoryMonthTilesNotifier
    extends AsyncNotifier<HistoryMonthTilesViewState>
    with LedgerBackedNotifier<HistoryMonthTilesViewState>
    implements HistoryMonthTilesViewModel {
  HistoryMonthTilesNotifier(this.key);

  final HistoryMonthTilesKey key;

  @override
  HistoryMonthTilesViewState build() {
    final queries = ref.watch(analysisQueriesProvider);
    final session = ref.watch(ledgerSessionProvider);
    if (queries == null || session == null) return _pendingState;

    final currentLedger = session.ledger;
    final revision = currentLedger.revision;
    final window = monthWindow(key.month);
    final biggest = queries.readBiggestEntries(window: window);
    final accounts = queries.readByAccount(window: window);
    if (_provesNoSpending(biggest, accounts, revision)) return _hiddenState;

    final ledgerState = currentLedger.state;
    return HistoryMonthTilesViewState(
      body: HistoryMonthTilesShown(
        biggest: _tile(
          biggest,
          revision,
          accepts: (_) => true,
          map: (entries) => biggestEntryRows(entries, ledgerState),
        ),
        byAccount: _tile(
          accounts,
          revision,
          accepts: (value) => value.window == window,
          map: accountActivityRows,
        ),
      ),
    );
  }

  @override
  void retry() {
    if (!ref.mounted) return;
    ref.read(analysisQueriesProvider)?.retry();
  }
}

final historyMonthTilesViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<
      HistoryMonthTilesNotifier,
      HistoryMonthTilesViewState,
      HistoryMonthTilesKey
    >(HistoryMonthTilesNotifier.new, retry: (_, _) => null);

bool _isCurrent<T>(AnalysisQueryResult<T> result, int revision) =>
    result.state == AnalysisQueryState.ready &&
    result.value != null &&
    result.sourceRevision == revision;

bool _provesNoSpending(
  AnalysisQueryResult<List<BiggestEntry>> biggest,
  AnalysisQueryResult<ByAccount> accounts,
  int revision,
) {
  final biggestEmpty = _isCurrent(biggest, revision) && biggest.value!.isEmpty;
  final accountsEmpty =
      _isCurrent(accounts, revision) &&
      accounts.value!.totalSpent == Decimal.zero;
  return biggestEmpty || accountsEmpty;
}

HistoryTile<R> _tile<T, R>(
  AnalysisQueryResult<T> result,
  int revision, {
  required bool Function(T value) accepts,
  required R Function(T value) map,
}) {
  if (result.state == AnalysisQueryState.failed) return HistoryTileFailed<R>();
  if (!_isCurrent(result, revision)) return HistoryTilePending<R>();
  final value = result.value as T;
  if (!accepts(value)) return HistoryTileFailed<R>();
  return HistoryTileReady<R>(map(value));
}

List<BiggestEntryRow> biggestEntryRows(
  List<BiggestEntry> entries,
  LedgerState ledger,
) {
  return List.unmodifiable(
    entries.take(_maximumBiggestRows).map((entry) {
      return _biggestEntryRow(entry, ledger);
    }),
  );
}

BiggestEntryRow _biggestEntryRow(BiggestEntry biggest, LedgerState ledger) {
  final entry = biggest.record.entry;
  final row = transactionRow(entry, ledger);
  final hasName = entry.name.isNotEmpty;
  return BiggestEntryRow(
    entryId: entry.id,
    date: entry.date,
    title: hasName ? entry.name : row.title,
    caption: hasName
        ? '${row.title}$_captionSeparator${row.accountLine}'
        : row.accountLine,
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
