import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/transactions/history_content.dart';
import 'package:spendwise/ui/transactions/transactions_scope.dart';
import 'package:spendwise/ui/transactions/transactions_view_model.dart';

import '../../support/step_recorder.dart';

void main() {
  Decimal dec(String value) => Decimal.parse(value);
  final today = DateTime.utc(2026, 6, 15);
  DateTime day(int d) => DateTime.utc(today.year, today.month, d);

  final account = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Checking',
    type: AccountType.checking,
  );
  final pocket = SubPocket(
    id: 'p0000000-0000-0000-0000-000000000001',
    name: 'Pocket',
  );

  Ledger buildLedger({Map<String, Entry> entries = const {}}) {
    return Ledger(
      state: LedgerState(
        moneySources: {
          account.id: MoneySource.account(account.addSubPocket(pocket.id)),
          pocket.id: MoneySource.pocket(pocket),
        },
        entries: entries,
      ),
    );
  }

  ProviderContainer containerFor(Ledger ledger) {
    final container = ProviderContainer(
      overrides: [
        ledgerProvider.overrideWithValue(ledger),
        clockProvider.overrideWithValue(() => today),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  TransactionsViewState stateOf(
    ProviderContainer container,
    TransactionsScope? scope,
  ) {
    final provider = transactionsViewModelProvider(scope);
    container.listen(provider, (_, _) {});
    return container.read(provider).requireValue;
  }

  group('unscoped screen', () {
    test('shows the default title', () async {
      final container = containerFor(buildLedger());
      final state = stateOf(container, null);

      expect(state.title, 'History');
    });
  });

  group('scoped screen', () {
    test('shows the scope title', () async {
      final scope = TransactionsScope(
        title: 'Checking',
        scopeIDs: {account.id, pocket.id},
      );
      final container = containerFor(buildLedger());
      final state = stateOf(container, scope);

      expect(state.title, 'Checking');
    });

    test('filters day sections to the scoped holders', () async {
      final scoped = Entry(
        amount: dec('-5'),
        name: 'in scope',
        sourceID: account.id,
        date: day(1),
      );
      final outOfScopeAccount = Account(
        id: 'a0000000-0000-0000-0000-000000000002',
        name: 'Savings',
        type: AccountType.savings,
      );
      final outOfScope = Entry(
        amount: dec('-5'),
        name: 'not in scope',
        sourceID: outOfScopeAccount.id,
        date: day(1),
      );
      final ledger = Ledger(
        state: LedgerState(
          moneySources: {
            account.id: MoneySource.account(account),
            outOfScopeAccount.id: MoneySource.account(outOfScopeAccount),
          },
          entries: {scoped.id: scoped, outOfScope.id: outOfScope},
        ),
      );
      final scope = TransactionsScope(
        title: 'Checking',
        scopeIDs: {account.id},
      );
      final container = containerFor(ledger);

      final state = stateOf(container, scope);

      expect(state.daySections, hasLength(1));
      expect(state.daySections.single.rows.single.title, isNot('not in scope'));
    });
  });

  group('totals', () {
    test('income and expenses sum the visible day sections', () async {
      final income = Entry(
        amount: dec('100'),
        name: 'Salary',
        sourceID: account.id,
        date: day(1),
      );
      final expense = Entry(
        amount: dec('-40'),
        name: 'Groceries',
        sourceID: account.id,
        date: day(2),
      );
      final ledger = buildLedger(
        entries: {income.id: income, expense.id: expense},
      );
      final container = containerFor(ledger);

      final state = stateOf(container, null);

      expect(state.income, dec('100'));
      expect(state.expenses, dec('40'));
      expect(state.total, dec('60'));
    });
  });

  group('lifetime', () {
    test('disposes when its last listener closes and restarts at the current '
        'month', () async {
      final container = containerFor(buildLedger());
      final provider = transactionsViewModelProvider(null);
      final subscription = container.listen(provider, (_, _) {});
      container.read(provider);
      container.read(provider.notifier).previousMonth();
      final current = DateTime.utc(today.year, today.month);
      expect(
        container.read(provider).value!.selectedDate,
        isNot(equals(current)),
      );

      subscription.close();
      await container.pump();

      final state = stateOf(container, null);
      expect(state.selectedDate, current);
    });
  });

  group('month selection', () {
    test('previous month crosses January into the prior December', () async {
      final container = containerFor(buildLedger());
      stateOf(container, null);
      final viewModel = container.read(
        transactionsViewModelProvider(null).notifier,
      );

      viewModel.setDate(DateTime.utc(2026, 1, 1));
      viewModel.previousMonth();

      final state = container.read(transactionsViewModelProvider(null)).value!;
      expect(state.selectedDate, DateTime.utc(2025, 12));
    });

    test('next month crosses December into the next January', () async {
      final container = containerFor(buildLedger());
      stateOf(container, null);
      final viewModel = container.read(
        transactionsViewModelProvider(null).notifier,
      );

      viewModel.setDate(DateTime.utc(2026, 12, 31, 23));
      viewModel.nextMonth();

      final state = container.read(transactionsViewModelProvider(null)).value!;
      expect(state.selectedDate, DateTime.utc(2027, 1));
    });

    test(
      'month commands normalize a non-UTC selection to UTC month start',
      () async {
        final container = containerFor(buildLedger());
        stateOf(container, null);
        final viewModel = container.read(
          transactionsViewModelProvider(null).notifier,
        );

        viewModel.setDate(DateTime.utc(2026, 3, 17, 22));
        viewModel.nextMonth();

        final state = container
            .read(transactionsViewModelProvider(null))
            .value!;
        expect(state.selectedDate, DateTime.utc(2026, 4));
        expect(state.selectedDate.isUtc, isTrue);
      },
    );

    test(
      'shows only the selected month in the scoped daily register',
      () async {
        final marchEntry = Entry(
          amount: dec('-5'),
          name: 'March',
          sourceID: account.id,
          date: DateTime.utc(2026, 3, 31),
        );
        final aprilEntry = Entry(
          amount: dec('-7'),
          name: 'April',
          sourceID: account.id,
          date: DateTime.utc(2026, 4, 1),
        );
        final container = containerFor(
          buildLedger(
            entries: {marchEntry.id: marchEntry, aprilEntry.id: aprilEntry},
          ),
        );
        final scope = TransactionsScope(
          title: 'Checking',
          scopeIDs: {account.id},
        );
        stateOf(container, scope);
        final viewModel = container.read(
          transactionsViewModelProvider(scope).notifier,
        );

        viewModel.setDate(DateTime.utc(2026, 3));

        final state = container
            .read(transactionsViewModelProvider(scope))
            .value!;
        expect(state.selectedDate, DateTime.utc(2026, 3));
        expect(
          state.daySections
              .expand((section) => section.rows)
              .map((row) => row.note),
          ['March'],
        );
      },
    );

    test(
      'scoped next month preserves filtering and refreshes totals',
      () async {
        final aprilExpense = Entry(
          amount: dec('-5'),
          name: 'April scoped expense',
          sourceID: account.id,
          date: DateTime.utc(2026, 4, 1),
        );
        final mayIncome = Entry(
          amount: dec('20'),
          name: 'May scoped income',
          sourceID: account.id,
          date: DateTime.utc(2026, 5, 2),
        );
        final outOfScope = Entry(
          amount: dec('-99'),
          name: 'May other account',
          sourceID: 'a0000000-0000-0000-0000-000000000002',
          date: DateTime.utc(2026, 5, 3),
        );
        final scope = TransactionsScope(
          title: 'Checking',
          scopeIDs: {account.id, pocket.id},
        );
        final container = containerFor(
          buildLedger(
            entries: {
              aprilExpense.id: aprilExpense,
              mayIncome.id: mayIncome,
              outOfScope.id: outOfScope,
            },
          ),
        );
        stateOf(container, scope);
        final viewModel = container.read(
          transactionsViewModelProvider(scope).notifier,
        );

        viewModel.setDate(DateTime.utc(2026, 4));
        viewModel.nextMonth();

        final state = container
            .read(transactionsViewModelProvider(scope))
            .value!;
        expect(state.title, 'Checking');
        expect(state.selectedDate, DateTime.utc(2026, 5));
        expect(state.daySections.expand((section) => section.rows).length, 1);
        expect(state.daySections.single.rows.single.id, mayIncome.id);
        expect(state.income, dec('20'));
        expect(state.expenses, Decimal.zero);
      },
    );

    test('shows an empty register for an empty selected month', () async {
      final container = containerFor(buildLedger());
      stateOf(container, null);
      final viewModel = container.read(
        transactionsViewModelProvider(null).notifier,
      );

      viewModel.setDate(DateTime.utc(2026, 5));

      final state = container.read(transactionsViewModelProvider(null)).value!;
      expect(state.daySections, isEmpty);
      expect(state.income, Decimal.zero);
      expect(state.expenses, Decimal.zero);
    });
  });

  group('history selection', () {
    final provider = transactionsViewModelProvider(null);

    TransactionsViewModel modelOf(ProviderContainer container) =>
        container.read(provider.notifier);

    TransactionsViewState current(ProviderContainer container) =>
        container.read(provider).requireValue;

    Entry coffee() => Entry(
      amount: dec('-5'),
      name: 'Coffee',
      sourceID: account.id,
      date: day(1),
    );

    test('defaults to the list view, no selected day and no query', () {
      final container = containerFor(buildLedger());

      final state = stateOf(container, null);

      expect(state.view, HistoryView.list);
      expect(state.selectedDay, isNull);
      expect(state.query, isEmpty);
    });

    test('showView keeps the selected month', () {
      final container = containerFor(buildLedger());
      stateOf(container, null);
      modelOf(container).setDate(DateTime.utc(2026, 3));

      modelOf(container).showView(HistoryView.calendar);

      final state = current(container);
      expect(state.view, HistoryView.calendar);
      expect(state.selectedDate, DateTime.utc(2026, 3));
    });

    test('selectDay normalizes a non-UTC day to UTC midnight', () {
      final container = containerFor(buildLedger());
      stateOf(container, null);

      modelOf(container).selectDay(DateTime.utc(2026, 3, 17, 22, 30));

      final selected = current(container).selectedDay!;
      expect(selected.isUtc, isTrue);
      expect(selected, DateTime.utc(2026, 3, 17));
    });

    test('a month change resets the selected day and keeps view and query', () {
      final container = containerFor(buildLedger());
      stateOf(container, null);
      modelOf(container).showView(HistoryView.calendar);
      modelOf(container).setQuery('cof');
      modelOf(container).selectDay(DateTime.utc(2026, 3, 17));

      modelOf(container).nextMonth();

      final state = current(container);
      expect(state.selectedDay, isNull);
      expect(state.view, HistoryView.calendar);
      expect(state.query, 'cof');
    });

    test('setDate resets the selected day and keeps view and query', () {
      final container = containerFor(buildLedger());
      stateOf(container, null);
      modelOf(container).showView(HistoryView.calendar);
      modelOf(container).setQuery('cof');
      modelOf(container).selectDay(DateTime.utc(2026, 3, 17));

      modelOf(container).setDate(DateTime.utc(2026, 8));

      final state = current(container);
      expect(state.selectedDay, isNull);
      expect(state.view, HistoryView.calendar);
      expect(state.query, 'cof');
    });

    test('showView, selectDay and setQuery leave the day sections alone', () {
      final entry = coffee();
      final container = containerFor(buildLedger(entries: {entry.id: entry}));
      final before = stateOf(container, null);

      modelOf(container).showView(HistoryView.calendar);
      modelOf(container).selectDay(day(1));
      modelOf(container).setQuery('cof');

      final after = current(container);
      expect(identical(after.daySections, before.daySections), isTrue);
      expect(after.income, before.income);
      expect(after.expenses, before.expenses);
    });

    test('setQuery keeps view, selected month and selected day', () {
      final container = containerFor(buildLedger());
      stateOf(container, null);
      modelOf(container).setDate(DateTime.utc(2026, 3));
      modelOf(container).showView(HistoryView.calendar);
      modelOf(container).selectDay(DateTime.utc(2026, 3, 9));

      modelOf(container).setQuery('rent');

      final state = current(container);
      expect(state.query, 'rent');
      expect(state.view, HistoryView.calendar);
      expect(state.selectedDate, DateTime.utc(2026, 3));
      expect(state.selectedDay, DateTime.utc(2026, 3, 9));
    });

    test('clearing the query restores the month, view and selected day', () {
      final container = containerFor(buildLedger());
      stateOf(container, null);
      modelOf(container).setDate(DateTime.utc(2026, 3));
      modelOf(container).showView(HistoryView.calendar);
      modelOf(container).selectDay(DateTime.utc(2026, 3, 9));
      modelOf(container).setQuery('rent');

      modelOf(container).setQuery('');

      final state = current(container);
      expect(state.query, isEmpty);
      expect(state.view, HistoryView.calendar);
      expect(state.selectedDate, DateTime.utc(2026, 3));
      expect(state.selectedDay, DateTime.utc(2026, 3, 9));
    });

    test('a ledger change keeps view, selected day and query', () {
      final ledger = buildLedger();
      final container = containerFor(ledger);
      stateOf(container, null);
      modelOf(container).showView(HistoryView.calendar);
      modelOf(container).selectDay(day(3));
      modelOf(container).setQuery('cof');
      final entry = coffee();

      ledger.commands.addEntry(entry);

      final state = current(container);
      expect(state.daySections.expand((s) => s.rows).map((r) => r.id), [
        entry.id,
      ]);
      expect(state.view, HistoryView.calendar);
      expect(state.selectedDay, day(3));
      expect(state.query, 'cof');
    });

    test('a change of today keeps view, selected day and query', () {
      var clock = DateTime.utc(2026, 3, 10);
      final container = ProviderContainer(
        overrides: [
          ledgerProvider.overrideWithValue(buildLedger()),
          clockProvider.overrideWith(
            (ref) =>
                () => clock,
          ),
        ],
      );
      addTearDown(container.dispose);
      stateOf(container, null);
      modelOf(container).showView(HistoryView.calendar);
      modelOf(container).selectDay(DateTime.utc(2026, 3, 5));
      modelOf(container).setQuery('cof');

      final before = current(container);
      clock = DateTime.utc(2026, 3, 11);
      container.invalidate(clockProvider);
      container.read(todayProvider);
      unawaited(container.pump());

      final state = current(container);
      expect(identical(state, before), isFalse);
      expect(state.view, HistoryView.calendar);
      expect(state.selectedDay, DateTime.utc(2026, 3, 5));
      expect(state.query, 'cof');
    });
  });

  group('deleteEntry', () {
    test('removes the entry from the ledger', () async {
      final entry = Entry(
        amount: dec('-5'),
        name: 'Coffee',
        sourceID: account.id,
        date: day(1),
      );
      final ledger = buildLedger(entries: {entry.id: entry});
      final container = containerFor(ledger);
      stateOf(container, null);
      final viewModel = container.read(
        transactionsViewModelProvider(null).notifier,
      );

      await viewModel.deleteEntry(entry.id);

      expect(ledger.state.entries.containsKey(entry.id), isFalse);
    });
  });

  group('archived entry', () {
    test('leaves the register and its totals', () async {
      final kept = Entry(
        amount: dec('-5'),
        name: 'Coffee',
        sourceID: account.id,
        date: day(1),
      );
      final archived = Entry(
        amount: dec('-8'),
        name: 'Lunch',
        sourceID: account.id,
        date: day(1),
      );
      final ledger = buildLedger(
        entries: {kept.id: kept, archived.id: archived},
      );
      final container = containerFor(ledger);
      stateOf(container, null);

      ledger.commands.archiveEntry(archived.id);

      final state = container.read(transactionsViewModelProvider(null)).value!;
      final rows = state.daySections.expand((section) => section.rows);
      expect(rows.map((row) => row.id), [kept.id]);
      expect(state.expenses, dec('5'));
    });
  });

  group('step emission', () {
    test(
      'openEntry emits EntryFormRequested with the resolved entry',
      () async {
        final entry = Entry(
          amount: dec('-5'),
          name: 'Coffee',
          sourceID: account.id,
          date: day(1),
        );
        final ledger = buildLedger(entries: {entry.id: entry});
        final container = containerFor(ledger);
        stateOf(container, null);
        final viewModel = container.read(
          transactionsViewModelProvider(null).notifier,
        );

        final recorder = StepRecorder<TransactionsStep>(viewModel);

        viewModel.openEntry(entry.id);

        expect((recorder.single as EntryFormRequested).entry.id, entry.id);
      },
    );

    test('requestTrends emits HistoryTrendsRequested', () {
      final container = containerFor(buildLedger());
      stateOf(container, null);
      final viewModel = container.read(
        transactionsViewModelProvider(null).notifier,
      );
      final recorder = StepRecorder<TransactionsStep>(viewModel);

      viewModel.requestTrends();

      expect(recorder.single, isA<HistoryTrendsRequested>());
    });

    test('a data refresh emits no step', () {
      final ledger = buildLedger();
      final container = containerFor(ledger);
      stateOf(container, null);
      final viewModel = container.read(
        transactionsViewModelProvider(null).notifier,
      );
      final recorder = StepRecorder<TransactionsStep>(viewModel);

      ledger.commands.addEntry(
        Entry(
          amount: dec('-5'),
          name: 'Coffee',
          sourceID: account.id,
          date: day(1),
        ),
      );
      viewModel.setDate(day(1));

      expect(recorder.steps, isEmpty);
    });

    test('emitting without a listener does not throw and is not replayed', () {
      final container = containerFor(buildLedger());
      stateOf(container, null);
      final viewModel = container.read(
        transactionsViewModelProvider(null).notifier,
      );

      expect(viewModel.requestTrends, returnsNormally);

      final recorder = StepRecorder<TransactionsStep>(viewModel);
      expect(recorder.steps, isEmpty);
    });
  });
}
