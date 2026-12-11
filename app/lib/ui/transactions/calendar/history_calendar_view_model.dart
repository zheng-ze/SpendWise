import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/summaries/calendar.dart';
import 'package:spendwise/ledger/analysis/summaries/upcoming.dart';
import 'package:spendwise/ui/transactions/calendar/history_calendar_view_state.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

const _captionSeparator = ' / ';

abstract class HistoryCalendarViewModel {
  void retry();
}

class HistoryCalendarNotifier extends AsyncNotifier<HistoryCalendarViewState>
    implements HistoryCalendarViewModel {
  HistoryCalendarNotifier(this.key);

  final HistoryCalendarKey key;

  @override
  HistoryCalendarViewState build() {
    final queries = ref.watch(analysisQueriesProvider);
    final session = ref.watch(ledgerSessionProvider);
    final isMissing = queries == null || session == null;
    if (isMissing) return const HistoryCalendarPending();

    final result = queries.readCalendarDays(window: monthWindow(key.month));
    if (result.state == AnalysisQueryState.failed) {
      return const HistoryCalendarFailed();
    }
    final days = result.value;
    final ledger = session.ledger;
    final isCurrent =
        result.state == AnalysisQueryState.ready &&
        days != null &&
        result.sourceRevision == ledger.revision;
    if (!isCurrent) return const HistoryCalendarPending();
    return HistoryCalendarReady(historyCalendarMonth(days, ledger.state));
  }

  @override
  void retry() {
    if (!ref.mounted) return;
    ref.read(analysisQueriesProvider)?.retry();
  }
}

final historyCalendarViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<
      HistoryCalendarNotifier,
      HistoryCalendarViewState,
      HistoryCalendarKey
    >(HistoryCalendarNotifier.new, retry: (_, _) => null);

HistoryCalendarMonth historyCalendarMonth(
  List<CalendarDay> days,
  LedgerState ledger,
) {
  final content = <DateTime, HistoryCalendarDay>{};
  final recordedDays = <DateTime>{};
  final planDays = <DateTime>{};
  HistoryCalendarPlanRow? nextPlan;
  for (final day in days) {
    final plans = [for (final plan in day.plans) _planRow(plan, ledger)];
    if (day.entries.isNotEmpty) recordedDays.add(day.date);
    if (plans.isNotEmpty) planDays.add(day.date);
    nextPlan ??= plans.firstOrNull;
    content[day.date] = HistoryCalendarDay(
      entries: [
        for (final record in day.entries) _entryRow(record.entry, ledger),
      ],
      plans: plans,
    );
  }
  return HistoryCalendarMonth(
    recordedDays: recordedDays,
    planDays: planDays,
    days: content,
    nextPlan: nextPlan,
  );
}

HistoryCalendarEntryRow _entryRow(Entry entry, LedgerState ledger) {
  final row = transactionRow(entry, ledger);
  final hasName = entry.name.isNotEmpty;
  return HistoryCalendarEntryRow(
    entryId: entry.id,
    title: hasName ? entry.name : row.title,
    caption: hasName
        ? '${row.title}$_captionSeparator${row.accountLine}'
        : row.accountLine,
    amount: row.amount,
  );
}

HistoryCalendarPlanRow _planRow(PlanOccurrence plan, LedgerState ledger) {
  final entry = plan.projected.entry;
  final row = transactionRow(entry, ledger);
  return HistoryCalendarPlanRow(
    date: plan.date,
    name: entry.name.isNotEmpty ? entry.name : row.title,
    amount: row.amount,
  );
}
