import 'dart:async';

import 'package:analysis/queries/calendar_days_query.dart';
import 'package:analysis/summaries/calendar.dart';
import 'package:analysis/summaries/upcoming.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/transactions/calendar/history_calendar_view_state.dart';
import 'package:spendwise/ui/transactions/daily_list/entry_row_labels.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

abstract class HistoryCalendarViewModel {
  void retry();
}

class HistoryCalendarNotifier
    extends AsyncNotifier<SectionState<HistoryCalendarMonth>>
    implements HistoryCalendarViewModel {
  new(this.key);

  final HistoryCalendarKey key;

  @override
  SectionState<HistoryCalendarMonth> build() {
    final queries = ref.watch(analysisQueriesProvider);
    final ledger = ref.watch(ledgerReadsProvider);
    final isMissing = queries == null || ledger == null;
    if (isMissing) return const SectionLoading();

    final result = queries.read(
      CalendarDaysQuery(window: monthWindow(key.month)),
    );
    return sectionStateOf(
      result,
      ledger.revision,
      (days) => historyCalendarMonth(days, ledger.state),
    );
  }

  @override
  void retry() {
    if (!ref.mounted) return;
    unawaited(ref.read(analysisQueriesProvider)?.retry());
  }
}

final AsyncNotifierProviderFamily<
  HistoryCalendarNotifier,
  SectionState<HistoryCalendarMonth>,
  HistoryCalendarKey
>
historyCalendarViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<
      HistoryCalendarNotifier,
      SectionState<HistoryCalendarMonth>,
      HistoryCalendarKey
    >(HistoryCalendarNotifier.new, retry: (_, _) => null);

HistoryCalendarMonth historyCalendarMonth(
  List<CalendarDay> days,
  LedgerView ledger,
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

HistoryCalendarEntryRow _entryRow(Entry entry, LedgerView ledger) {
  final row = transactionRow(entry, ledger);
  final labels = entryRowLabels(entry, row);
  return HistoryCalendarEntryRow(
    entryId: entry.id,
    title: labels.title,
    caption: labels.caption,
    amount: row.amount,
  );
}

HistoryCalendarPlanRow _planRow(PlanOccurrence plan, LedgerView ledger) {
  final entry = plan.projected.entry;
  final row = transactionRow(entry, ledger);
  return HistoryCalendarPlanRow(
    date: plan.date,
    name: entry.name.isNotEmpty ? entry.name : row.title,
    amount: row.amount,
  );
}
