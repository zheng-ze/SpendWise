import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/command_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/transactions/daily_list/day_sections.dart';
import 'package:spendwise/ui/transactions/history_content.dart';
import 'package:spendwise/ui/transactions/transactions_scope.dart';

enum TransactionsScreenMode { daily, monthly }

sealed class TransactionsStep;

class EntryFormRequested extends TransactionsStep {
  new(this.entry);

  final Entry entry;
}

class HistoryTrendsRequested extends TransactionsStep;

class TransactionsViewState {
  const new({
    required this.title,
    required this.selectedDate,
    required this.daySections,
    required this.income,
    required this.expenses,
    this.view = HistoryView.list,
    this.selectedDay,
    this.query = '',
  });

  final String title;
  final DateTime selectedDate;
  final List<DaySection> daySections;
  final Decimal income;
  final Decimal expenses;
  final HistoryView view;
  final DateTime? selectedDay;
  final String query;

  Decimal get total => income - expenses;

  TransactionsViewState copyWith({
    DateTime? selectedDate,
    List<DaySection>? daySections,
    Decimal? income,
    Decimal? expenses,
    HistoryView? view,
    DateTime? Function()? selectedDay,
    String? query,
  }) {
    return TransactionsViewState(
      title: title,
      selectedDate: selectedDate ?? this.selectedDate,
      daySections: daySections ?? this.daySections,
      income: income ?? this.income,
      expenses: expenses ?? this.expenses,
      view: view ?? this.view,
      selectedDay: selectedDay == null ? this.selectedDay : selectedDay(),
      query: query ?? this.query,
    );
  }
}

abstract class TransactionsViewModel {
  void setDate(DateTime date);
  void previousMonth();
  void nextMonth();
  void showView(HistoryView view);
  void selectDay(DateTime day);
  void setQuery(String query);
  Future<void> deleteEntry(String id);
  void openEntry(String id);
  void requestTrends();
}

class TransactionsNotifier extends AsyncNotifier<TransactionsViewState>
    with
        LedgerBackedNotifier<TransactionsViewState>,
        StepEmitter<TransactionsStep>
    implements TransactionsViewModel {
  new(this.scope);

  final TransactionsScope? scope;

  Set<String>? get _scopeIDs => scope?.scopeIDs;

  @override
  TransactionsViewState build() {
    ref.watch(ledgerReadsProvider);
    final currentLedger = ledger;
    final today = ref.watch(todayProvider);
    currentLedger.addListener(_onLedgerChanged);
    ref.onDispose(() => currentLedger.removeListener(_onLedgerChanged));
    final previous = state.value;
    return _buildState(
      currentLedger.state,
      selectedDate: previous?.selectedDate ?? startOfMonthUtc(today),
      previous: previous,
    );
  }

  void _onLedgerChanged() {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      _buildState(
        ledger.state,
        selectedDate: current.selectedDate,
        previous: current,
      ),
    );
  }

  TransactionsViewState _buildState(
    LedgerView ledgerState, {
    required DateTime selectedDate,
    TransactionsViewState? previous,
  }) {
    final sections = daySections(
      ledgerState.entries.values,
      ledgerState,
      interval: monthWindow(selectedDate),
      sourceScope: _scopeIDs,
    );

    var income = Decimal.zero;
    var expenses = Decimal.zero;
    for (final section in sections) {
      income += section.income;
      expenses += section.expenses;
    }

    return TransactionsViewState(
      title: scope?.title ?? 'History',
      selectedDate: selectedDate,
      daySections: sections,
      income: income,
      expenses: expenses,
      view: previous?.view ?? HistoryView.list,
      selectedDay: previous?.selectedDay,
      query: previous?.query ?? '',
    );
  }

  @override
  void setDate(DateTime date) {
    final current = state.value;
    if (current == null) return;
    final previous = current.copyWith(selectedDay: () => null);
    updateState(
      (_) => _buildState(ledger.state, selectedDate: date, previous: previous),
    );
  }

  @override
  void showView(HistoryView view) {
    updateState((current) => current.copyWith(view: view));
  }

  @override
  void selectDay(DateTime day) {
    final normalized = startOfDayUtc(day);
    updateState((current) => current.copyWith(selectedDay: () => normalized));
  }

  @override
  void setQuery(String query) {
    updateState((current) => current.copyWith(query: query));
  }

  @override
  void previousMonth() => _shiftMonth(-1);

  @override
  void nextMonth() => _shiftMonth(1);

  void _shiftMonth(int direction) {
    final current = state.value;
    if (current == null) return;
    final date = shiftMonthThenClampDayUtc(
      current.selectedDate,
      direction,
      day: 1,
    );
    setDate(date);
  }

  @override
  Future<void> deleteEntry(String id) async {
    ref.read(entryCommandsProvider).deleteEntry(id);
  }

  @override
  void openEntry(String id) {
    final entry = ledger.state.entries[id];
    if (entry == null) return;
    emitStep(EntryFormRequested(entry));
  }

  @override
  void requestTrends() => emitStep(HistoryTrendsRequested());
}

final AsyncNotifierProviderFamily<
  TransactionsNotifier,
  TransactionsViewState,
  TransactionsScope?
>
transactionsViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<TransactionsNotifier, TransactionsViewState, TransactionsScope?>(
      TransactionsNotifier.new,
      retry: (_, _) => null,
    );
