import 'dart:async';

import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:analysis/read_models/first_record_month.dart';
import 'package:analysis/read_models/safe_to_spend_computation.dart';
import 'package:analysis/read_models/subscriptions_computation.dart';
import 'package:analysis/summaries/month_pace.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/settings/chosen_source_ids.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/overview_widget_kind.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_notices.dart';
import 'package:spendwise/ui/overview/overview_pace_mapping.dart';
import 'package:spendwise/ui/overview/overview_safe_to_spend_mapping.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';
import 'package:spendwise/ui/overview/overview_section_providers.dart';
import 'package:spendwise/ui/overview/overview_steps.dart';
import 'package:spendwise/ui/overview/overview_subscriptions_mapping.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

import '../../support/step_recorder.dart';
import 'overview_fixture.dart';

Future<ProviderContainer> _keptContainer(Ledger ledger) async {
  final container = overviewContainer(ledger)
    ..listen(overviewViewModelProvider, (_, _) {});
  await settleAnalysis(container, ledger);
  return container;
}

Future<ProviderContainer> _chosenContainer(
  Ledger ledger,
  Set<String> chosen,
) async {
  final preferences = DisplayPreferences(
    accountBalanceIDs: ChosenSourceIDs(chosen),
  );
  final container = overviewContainer(ledger, preferences: preferences)
    ..listen(overviewViewModelProvider, (_, _) {});
  await settleAnalysis(container, ledger);
  return container;
}

OverviewSnapshot _viewState(ProviderContainer container) =>
    OverviewSnapshot(container);

StepRecorder<OverviewStep> _recordSteps(ProviderContainer container) =>
    StepRecorder(container.read(overviewViewModelProvider.notifier));

DisplayPreferencesNotifier _preferences(ProviderContainer container) =>
    container.read(displayPreferencesProvider.notifier);

Future<int> _rebuildsAfter(
  ProviderContainer container,
  ProviderListenable<Object?> section,
  DisplayPreferences Function(DisplayPreferences current) change,
) async {
  var rebuilds = 0;
  container.listen(section, (_, _) => rebuilds++);
  final current = container.read(displayPreferencesProvider);
  await _preferences(container).replace(change(current));
  await container.pump();
  return rebuilds;
}

const _pocketID = 'abcdef12-3456-4abc-8def-abcdef123456';
const _pocketName = 'Holiday fund';
const _otherPocketID = 'fedcba98-7654-4fed-8cba-fedcba987654';

Ledger _pocketLedger() {
  final ledger = Ledger(state: defaultState());
  ledger.commands.addPocket(
    SubPocket(id: _pocketID, name: _pocketName),
    savingsID,
  );
  ledger.commands.addPocket(
    SubPocket(id: _otherPocketID, name: 'Rainy day'),
    checkingID,
  );
  ledger.commands.addEntry(
    entry(
      90,
      '120.00',
      DateTime.utc(2026, 10, 4),
      name: 'To pocket',
      destinationID: _pocketID,
    ),
  );
  return ledger;
}

Future<ProviderContainer> _pocketContainer(
  Ledger ledger, {
  String? chosen,
}) async {
  final preferences = DisplayPreferences(savingsPocketID: chosen);
  final container = overviewContainer(ledger, preferences: preferences)
    ..listen(overviewViewModelProvider, (_, _) {});
  await settleAnalysis(container, ledger);
  return container;
}

OverviewSavingsPocket? _savingsPocket(ProviderContainer container) =>
    _viewState(container).savingsPocket;

OverviewSafeToSpend? _safeToSpendCard(ProviderContainer container) =>
    _viewState(container).safeToSpend.valueOrNull;

OverviewSafeToSpendFigures _expectedFigures(LedgerView state) =>
    overviewSafeToSpend(safeToSpend(ledger: state, today: fixtureToday));

Ledger _ledgerOf(List<Account> accounts) {
  final state = LedgerState();
  accounts.forEach(state.addAccount);
  return Ledger(state: state);
}

Ledger _paceHistoryLedger() {
  final ledger = Ledger(state: defaultState());
  final months = [DateTime.utc(2026, 6, 10), DateTime.utc(2026, 7, 10)];
  final more = [DateTime.utc(2026, 8, 10), DateTime.utc(2026, 9, 10)];
  var id = 100;
  for (final date in [...months, ...more]) {
    ledger.commands.addEntry(
      entry(id++, '-60.00', date, name: 'History', categoryID: groceriesID),
    );
  }
  return ledger;
}

OverviewPaceVsUsual _expectedPace(LedgerView state) => overviewPaceVsUsual(
  monthPace(
    items: analysisItems(state),
    firstRecordMonth: firstRecordMonth(state),
    today: fixtureToday,
  ),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('account balances', () {
    test('rows follow the chosen preferences', () async {
      final container = await _chosenContainer(Ledger(state: defaultState()), {
        savingsID,
      });

      final rows = _viewState(container).accountBalances;

      expect(rows.map((row) => row.id), [savingsID]);
      expect(rows.single.total, '500.00');
    });

    test('nothing chosen gives no rows', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));

      expect(_viewState(container).accountBalances, isEmpty);
    });

    test('binning the chosen account empties the rows', () async {
      final ledger = Ledger(state: defaultState());
      final container = await _chosenContainer(ledger, {savingsID});

      ledger.commands.deleteAccount(savingsID);
      await settleAnalysis(container, ledger);

      expect(_viewState(container).accountBalances, isEmpty);
    });

    test(
      'choosing another account through preferences rebuilds rows',
      () async {
        final container = await _chosenContainer(
          Ledger(state: defaultState()),
          {savingsID},
        );
        final current = container.read(displayPreferencesProvider);

        await _preferences(container).replace(
          current.copyWith(
            accountBalanceIDs: ChosenSourceIDs(const {checkingID}),
          ),
        );
        await container.pump();

        final rows = _viewState(container).accountBalances;
        expect(rows.map((row) => row.id), [checkingID]);
      },
    );

    test('a change to other preferences does not rebuild', () async {
      final container = await _chosenContainer(Ledger(state: defaultState()), {
        savingsID,
      });

      final rebuilds = await _rebuildsAfter(
        container,
        overviewAccountBalancesProvider,
        (current) =>
            current.copyWith(overviewWidgets: [OverviewWidgetKind.today]),
      );

      expect(rebuilds, 0);
    });

    test('equal chosen IDs in a new instance do not rebuild', () async {
      final container = await _chosenContainer(Ledger(state: defaultState()), {
        savingsID,
      });

      final rebuilds = await _rebuildsAfter(
        container,
        overviewAccountBalancesProvider,
        (current) => current.copyWith(
          accountBalanceIDs: ChosenSourceIDs(const {savingsID}),
          overviewWidgets: [OverviewWidgetKind.today],
        ),
      );

      expect(rebuilds, 0);
    });

    test('a change to the chosen IDs rebuilds once', () async {
      final container = await _chosenContainer(Ledger(state: defaultState()), {
        savingsID,
      });

      final rebuilds = await _rebuildsAfter(
        container,
        overviewAccountBalancesProvider,
        (current) => current.copyWith(
          accountBalanceIDs: ChosenSourceIDs(const {savingsID, checkingID}),
        ),
      );

      expect(rebuilds, 1);
    });
  });

  group('Account picker step', () {
    test('requestAccountPicker emits choices and the chosen set', () async {
      final state = defaultState();
      final container = await _chosenContainer(Ledger(state: state), {
        savingsID,
      });
      final notifier = container.read(overviewViewModelProvider.notifier);

      final steps = _recordSteps(container);

      notifier.requestAccountPicker();

      final requested = steps.single as OverviewAccountPickerRequested;
      expect(requested.choices, overviewAccountChoices(state));
      expect(requested.chosen, {savingsID});
    });

    test('the chosen set keeps the stored ID of a binned account', () async {
      final ledger = Ledger(state: defaultState());
      final container = await _chosenContainer(ledger, {savingsID, checkingID});
      ledger.commands.deleteAccount(savingsID);
      await settleAnalysis(container, ledger);

      final steps = _recordSteps(container);

      container.read(overviewViewModelProvider.notifier).requestAccountPicker();

      final requested = steps.single as OverviewAccountPickerRequested;
      expect(requested.chosen, {savingsID, checkingID});
      expect(
        requested.choices.map((choice) => choice.id),
        isNot(contains(savingsID)),
      );
    });

    test(
      'setChosenAccounts writes the set and keeps other preferences',
      () async {
        final container = await _keptContainer(Ledger(state: defaultState()));
        final widgets = [OverviewWidgetKind.today, OverviewWidgetKind.insights];
        final before = container
            .read(displayPreferencesProvider)
            .copyWith(
              overviewWidgets: widgets,
              chartColours: ChartColours.themeShades,
            );
        await _preferences(container).replace(before);

        container.read(overviewViewModelProvider.notifier).setChosenAccounts({
          savingsID,
          cardID,
        });
        await container.pump();

        final after = container.read(displayPreferencesProvider);
        expect(after.accountBalanceIDs.ids, {savingsID, cardID});
        expect(
          after,
          before.copyWith(accountBalanceIDs: after.accountBalanceIDs),
        );
        expect(_viewState(container).accountBalances.map((row) => row.id), [
          savingsID,
          cardID,
        ]);
      },
    );
  });

  group('Safe to spend', () {
    test('a fresh ledger with a checking account gives the figures', () async {
      final ledger = _ledgerOf([
        Account(id: checkingID, name: 'Checking', type: AccountType.checking),
      ]);
      final container = await _keptContainer(ledger);

      expect(_safeToSpendCard(container), _expectedFigures(ledger.state));
    });

    test('only a card and an investment account give no account', () async {
      final ledger = _ledgerOf([
        Account(
          id: cardID,
          name: 'Amex Card',
          type: AccountType.card,
          statementDay: 15,
        ),
        Account(id: savingsID, name: 'Brokerage', type: AccountType.investment),
      ]);
      final container = await _keptContainer(ledger);

      expect(_safeToSpendCard(container), const OverviewSafeToSpendNoAccount());
    });

    test('binning the only checking account gives no account', () async {
      final ledger = _ledgerOf([
        Account(id: checkingID, name: 'Checking', type: AccountType.checking),
      ]);
      final container = await _keptContainer(ledger);
      expect(_safeToSpendCard(container), isA<OverviewSafeToSpendFigures>());

      ledger.commands.deleteAccount(checkingID);
      await settleAnalysis(container, ledger);

      expect(_safeToSpendCard(container), const OverviewSafeToSpendNoAccount());
    });

    test('a change to other preferences does not rebuild', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));

      final rebuilds = await _rebuildsAfter(
        container,
        overviewSafeToSpendProvider,
        (current) =>
            current.copyWith(overviewWidgets: [OverviewWidgetKind.today]),
      );

      expect(rebuilds, 0);
    });
  });

  group('Safe to spend steps', () {
    test('a pending step leaves every card state unchanged', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final before = _viewState(container);

      container.read(overviewViewModelProvider.notifier).requestPlans();

      final after = _viewState(container);
      expect(after.safeToSpend, before.safeToSpend);
      expect(after.savingsPocket, before.savingsPocket);
      expect(after.cardStatements, before.cardStatements);
      expect(
        after.accountBalances.map((row) => row.id),
        before.accountBalances.map((row) => row.id),
      );
      expect(
        after.thisMonth.valueOrNull?.caption,
        before.thisMonth.valueOrNull?.caption,
      );
    });

    test('requestPlans emits a plans request', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final notifier = container.read(overviewViewModelProvider.notifier);
      final steps = _recordSteps(container);

      notifier.requestPlans();

      expect(steps.single, isA<OverviewPlansRequested>());
    });
  });

  group('Savings pocket', () {
    test('no chosen pocket gives no card', () async {
      final container = await _pocketContainer(_pocketLedger());

      expect(_savingsPocket(container), isNull);
    });

    test('a stored active pocket ID gives its name and balance', () async {
      final container = await _pocketContainer(
        _pocketLedger(),
        chosen: _pocketID,
      );

      expect(
        _savingsPocket(container),
        const OverviewSavingsPocket(name: _pocketName, balance: '120.00'),
      );
    });

    test(
      'binning the pocket hides the card and restoring brings it back',
      () async {
        final ledger = _pocketLedger();
        final container = await _pocketContainer(ledger, chosen: _pocketID);

        ledger.commands.deletePocket(_pocketID);
        await settleAnalysis(container, ledger);
        expect(_savingsPocket(container), isNull);
        expect(
          container.read(displayPreferencesProvider).savingsPocketID,
          _pocketID,
        );

        ledger.commands.restorePocket(_pocketID);
        await settleAnalysis(container, ledger);
        expect(_savingsPocket(container)?.name, _pocketName);
      },
    );

    test('binning the parent account hides the card', () async {
      final ledger = _pocketLedger();
      final container = await _pocketContainer(ledger, chosen: _pocketID);

      ledger.commands.deleteAccount(savingsID);
      await settleAnalysis(container, ledger);

      expect(_savingsPocket(container), isNull);
    });

    test('purging a binned pocket keeps the stored ID and no card', () async {
      final ledger = _pocketLedger();
      final container = await _pocketContainer(ledger, chosen: _pocketID);

      ledger.commands.deletePocket(_pocketID);
      ledger.commands.purgePocket(_pocketID);
      await settleAnalysis(container, ledger);

      expect(_savingsPocket(container), isNull);
      expect(
        container.read(displayPreferencesProvider).savingsPocketID,
        _pocketID,
      );
    });

    test('requestPocketPicker emits the grouped active pockets', () async {
      final ledger = _pocketLedger();
      final container = await _pocketContainer(ledger);
      final notifier = container.read(overviewViewModelProvider.notifier);

      final steps = _recordSteps(container);

      notifier.requestPocketPicker();

      final requested = steps.single as OverviewPocketPickerRequested;
      expect(requested.groups, overviewPocketGroups(ledger.state));
      expect(requested.groups, isNotEmpty);
    });

    test(
      'setSavingsPocket writes the ID and keeps other preferences',
      () async {
        final container = await _pocketContainer(_pocketLedger());
        final widgets = [OverviewWidgetKind.today, OverviewWidgetKind.insights];
        final before = container
            .read(displayPreferencesProvider)
            .copyWith(
              overviewWidgets: widgets,
              chartColours: ChartColours.themeShades,
            );
        await _preferences(container).replace(before);

        container
            .read(overviewViewModelProvider.notifier)
            .setSavingsPocket(_pocketID);
        await container.pump();

        final after = container.read(displayPreferencesProvider);
        expect(after.savingsPocketID, _pocketID);
        expect(after, before.copyWith(savingsPocketID: () => _pocketID));
        expect(_savingsPocket(container)?.name, _pocketName);
      },
    );
  });

  group('Pace vs usual', () {
    test('too little history gives the history-needed state', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));

      expect(
        _viewState(container).paceVsUsual.valueOrNull,
        isA<OverviewPaceHistoryNeeded>(),
      );
      expect(_viewState(container).paceVsUsual, isNot(isSectionFailed));
    });

    test('enough complete months give the mapped pace', () async {
      final ledger = _paceHistoryLedger();
      final container = await _keptContainer(ledger);

      final pace = _viewState(container).paceVsUsual.valueOrNull;

      expect(pace, isA<OverviewPaceAvailable>());
      expect(pace, _expectedPace(ledger.state));
    });

    test('the state is null while the read computes', () async {
      final ledger = Ledger(state: defaultState());
      final container = overviewContainer(
        ledger,
        runner: (state) => Completer<List<AnalysisItem>>().future,
      )..listen(overviewViewModelProvider, (_, _) {});
      await pumpEventQueue();

      final viewState = _viewState(container);
      expect(viewState.paceVsUsual, isSectionLoading);
      expect(viewState.paceVsUsual, isNot(isSectionFailed));
    });

    test('a failed read is flagged and Retry recomputes', () async {
      final ledger = Ledger(state: defaultState());
      var failing = true;
      final container = overviewContainer(
        ledger,
        runner: (state) => failing
            ? Future.error(StateError('boom'))
            : syncComputeRunner(state),
      )..listen(overviewViewModelProvider, (_, _) {});
      await pumpEventQueue();
      expect(_viewState(container).paceVsUsual, isSectionFailed);

      failing = false;
      container.read(overviewViewModelProvider.notifier).retryReads();
      await settleAnalysis(container, ledger);

      expect(_viewState(container).paceVsUsual, isNot(isSectionFailed));
      expect(_viewState(container).paceVsUsual, isSectionReady);
    });

    test('emitting a step leaves the state unchanged', () async {
      final container = await _keptContainer(_paceHistoryLedger());
      final before = _viewState(container);
      final steps = _recordSteps(container);

      container.read(overviewViewModelProvider.notifier).requestPlans();

      final after = _viewState(container);
      expect(steps.steps, hasLength(1));
      expect(after.paceVsUsual, before.paceVsUsual);
      expect(after.paceVsUsual, before.paceVsUsual);
    });
  });

  test('failed mixed reads are flagged and Retry recomputes', () async {
    final ledger = Ledger(state: defaultState());
    var failing = true;
    final container = overviewContainer(
      ledger,
      runner: (state) =>
          failing ? Future.error(StateError('boom')) : syncComputeRunner(state),
    )..listen(overviewViewModelProvider, (_, _) {});
    await pumpEventQueue();
    final failed = OverviewSnapshot(container);
    expect(failed.today, isSectionFailed);
    expect(failed.thisMonth, isSectionFailed);
    expect(failed.budgetWatch, isSectionFailed);
    expect(failed.recent, isSectionReady);
    expect(failed.insights, isSectionFailed);
    expect(failed.insightsSettledEmpty, isFalse);
    expect(failed.weekSoFar, isSectionFailed);

    failing = false;
    container.read(overviewViewModelProvider.notifier).retryReads();
    await settleAnalysis(container, ledger);

    final viewState = OverviewSnapshot(container);
    expect(viewState.today, isNot(isSectionFailed));
    expect(viewState.thisMonth, isNot(isSectionFailed));
    expect(viewState.budgetWatch, isNot(isSectionFailed));
    expect(viewState.budgetWatch.valueOrNull!.cards, isEmpty);
    expect(viewState.insights, isNot(isSectionFailed));
    expect(viewState.weekSoFar, isNot(isSectionFailed));
    expect(viewState.today.valueOrNull!.spent, Decimal.parse('45.70'));
    final figures = viewState.thisMonth.valueOrNull!.figures!;
    expect(figures.spent, '-53.70');
    expect(figures.income, '+3,200.00');
    expect(figures.net, '+3,146.30');
  });

  test('a failed breakdown read is flagged and Retry recomputes', () async {
    final ledger = Ledger(state: defaultState());
    var failing = true;
    final container = overviewContainer(
      ledger,
      runner: (state) =>
          failing ? Future.error(StateError('boom')) : syncComputeRunner(state),
    )..listen(overviewViewModelProvider, (_, _) {});
    await pumpEventQueue();
    final failed = OverviewSnapshot(container);
    expect(failed.topCategories, isSectionFailed);

    failing = false;
    container.read(overviewViewModelProvider.notifier).retryReads();
    await settleAnalysis(container, ledger);

    final viewState = OverviewSnapshot(container);
    expect(viewState.topCategories, isNot(isSectionFailed));
    expect(viewState.topCategories, isSectionReady);
  });

  test('a failed month spread read is flagged and Retry recomputes', () async {
    final ledger = Ledger(state: defaultState());
    var failing = true;
    final container = overviewContainer(
      ledger,
      runner: (state) =>
          failing ? Future.error(StateError('boom')) : syncComputeRunner(state),
    )..listen(overviewViewModelProvider, (_, _) {});
    await pumpEventQueue();
    final failed = OverviewSnapshot(container);
    expect(failed.spendingOverTime, isSectionFailed);

    failing = false;
    container.read(overviewViewModelProvider.notifier).retryReads();
    await settleAnalysis(container, ledger);

    final viewState = OverviewSnapshot(container);
    expect(viewState.spendingOverTime, isNot(isSectionFailed));
    expect(viewState.spendingOverTime, isSectionReady);
  });

  test('Spending over time rolls over to the new month with the day', () async {
    var now = DateTime.utc(2026, 10, 31);
    final ledger = Ledger(state: defaultState());
    final container = overviewContainer(ledger, clock: () => now)
      ..listen(overviewViewModelProvider, (_, _) {});
    await settleAnalysis(container, ledger);

    now = DateTime.utc(2026, 11);
    container.invalidate(todayProvider);
    await settleAnalysis(container, ledger);

    final viewState = OverviewSnapshot(container);
    expect(
      viewState.spendingOverTime.valueOrNull!.rangeTitle,
      'Dec 2025 - Nov 2026',
    );
    expect(viewState.spendingOverTime, isNot(isSectionFailed));
  });

  test('This month rolls over to the new month with the day', () async {
    var now = DateTime.utc(2026, 10, 31);
    final ledger = Ledger(state: defaultState());
    final container = overviewContainer(ledger, clock: () => now)
      ..listen(overviewViewModelProvider, (_, _) {});
    await settleAnalysis(container, ledger);

    now = DateTime.utc(2026, 11);
    container.invalidate(todayProvider);
    await settleAnalysis(container, ledger);

    final month = OverviewSnapshot(container).thisMonth.valueOrNull!;
    expect(month.caption, 'November');
    expect(month.figures!.spent, '-1,200.00');
    expect(month.figures!.income, '0.00');
    expect(month.figures!.net, '-1,200.00');
  });

  group('History step', () {
    test('requestHistory emits an overview history request', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final steps = _recordSteps(container);

      container.read(overviewViewModelProvider.notifier).requestHistory();

      expect(steps.single, isA<OverviewHistoryRequested>());
    });

    test('a ledger change emits no step', () async {
      final ledger = Ledger(state: defaultState());
      final container = await _keptContainer(ledger);
      final steps = _recordSteps(container);

      ledger.commands.addEntry(entry(9, '-1.00', fixtureToday, name: 'Newest'));
      await settleAnalysis(container, ledger);

      expect(_viewState(container).recent.valueOrNull!.first.title, 'Newest');
      expect(steps.steps, isEmpty);
    });

    test(
      'a step emitted with no listener is dropped and not replayed',
      () async {
        final container = await _keptContainer(Ledger(state: defaultState()));
        final notifier = container.read(overviewViewModelProvider.notifier);

        expect(notifier.requestHistory, returnsNormally);
        final steps = _recordSteps(container);
        await container.pump();

        expect(steps.steps, isEmpty);
      },
    );

    test('an unmounted view model emits no step', () async {
      final container = overviewContainer(Ledger(state: defaultState()));
      final mounted = container.listen(overviewViewModelProvider, (_, _) {});
      final notifier = container.read(overviewViewModelProvider.notifier);
      final steps = _recordSteps(container);

      mounted.close();
      await container.pump();
      notifier.requestHistory();

      expect(steps.steps, isEmpty);
    });
  });

  group('Subscriptions', () {
    test('a ledger with no plans gives the empty state', () async {
      final container = await _keptContainer(Ledger(state: emptyState()));

      expect(
        _viewState(container).subscriptions.valueOrNull,
        isA<OverviewSubscriptionsEmpty>(),
      );
    });

    test('a ledger with plans gives the mapped subscriptions', () async {
      final ledger = Ledger(state: defaultState());
      final container = await _keptContainer(ledger);

      final value = _viewState(container).subscriptions.valueOrNull;
      final expected = overviewSubscriptions(
        subscriptions(ledger: ledger.state, today: fixtureToday),
        ledger.state,
      );

      expect(value, isA<OverviewSubscriptionsAvailable>());
      final actual = value! as OverviewSubscriptionsAvailable;
      final wanted = expected as OverviewSubscriptionsAvailable;
      expect(actual.monthlyTotal, wanted.monthlyTotal);
      expect(actual.planCountLabel, wanted.planCountLabel);
      expect(
        [for (final row in actual.rows) (row.title, row.caption, row.amount)],
        [for (final row in wanted.rows) (row.title, row.caption, row.amount)],
      );
    });

    test('requestAddPlan emits an Add a plan request', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final notifier = container.read(overviewViewModelProvider.notifier);
      final steps = _recordSteps(container);

      notifier.requestAddPlan();

      expect(steps.single, isA<OverviewAddPlanRequested>());
    });

    test('emitting a step keeps the subscriptions state', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final before = _viewState(container);
      final steps = _recordSteps(container);

      container.read(overviewViewModelProvider.notifier).requestPlans();

      final after = _viewState(container);
      expect(steps.steps, hasLength(1));
      expect(before.subscriptions, isNotNull);
      expect(after.subscriptions, before.subscriptions);
    });
  });

  group('Needs attention', () {
    test('a ledger with every entry categorized gives no attention', () async {
      final state = emptyState()
        ..addEntry(
          entry(
            1,
            '-10.00',
            DateTime.utc(2026, 10, 2),
            categoryID: groceriesID,
          ),
        );
      final container = await _keptContainer(Ledger(state: state));

      expect(_viewState(container).attention, isNull);
    });

    test('an uncategorized entry gives the mapped attention', () async {
      final state = emptyState()
        ..addEntry(
          entry(1, '-10.00', DateTime.utc(2026, 10, 2), name: 'NTUC FP 0210'),
        );
      final ledger = Ledger(state: state);
      final container = await _keptContainer(ledger);

      final attention = _viewState(container).attention!;

      expect(attention.countLabel, overviewAttentionOneItem);
      expect(attention.rows.single.entryId, entryID(1));
    });

    test('categorizing the entry clears the attention', () async {
      final state = emptyState();
      final uncategorized = entry(1, '-10.00', DateTime.utc(2026, 10, 2));
      state.addEntry(uncategorized);
      final ledger = Ledger(state: state);
      final container = await _keptContainer(ledger);

      ledger.commands.updateEntry(
        entry(1, '-10.00', DateTime.utc(2026, 10, 2), categoryID: groceriesID),
      );
      await settleAnalysis(container, ledger);

      expect(_viewState(container).attention, isNull);
    });
  });

  group('Plans step', () {
    test('reviewPlans emits a plans request', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final notifier = container.read(overviewViewModelProvider.notifier);
      final steps = _recordSteps(container);

      notifier.runNoticeAction(OverviewNoticeAction.reviewPlans);

      expect(steps.single, isA<OverviewPlansRequested>());
    });
  });

  group('Budgets step', () {
    test('requestBudgets emits a budgets request', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final notifier = container.read(overviewViewModelProvider.notifier);
      final steps = _recordSteps(container);

      notifier.requestBudgets();

      expect(steps.single, isA<OverviewBudgetsRequested>());
    });

    test('requestTrends emits a trends request', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final notifier = container.read(overviewViewModelProvider.notifier);
      final steps = _recordSteps(container);

      notifier.requestTrends();

      expect(steps.single, isA<OverviewTrendsRequested>());
    });

    test('requestEditOverview emits an edit-overview request', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final notifier = container.read(overviewViewModelProvider.notifier);
      final steps = _recordSteps(container);

      notifier.requestEditOverview();

      expect(steps.single, isA<OverviewEditOverviewRequested>());
    });
  });

  group('Budget step', () {
    test('openBudget emits a budget request', () async {
      final state = defaultState();
      final budgetID = state.budgets.keys.single;
      final container = await _keptContainer(Ledger(state: state));
      final notifier = container.read(overviewViewModelProvider.notifier);
      final steps = _recordSteps(container);

      notifier.openBudget(budgetID);

      final requested = steps.single as OverviewBudgetRequested;
      expect(requested.budgetID, budgetID);
    });

    test('openBudget emits nothing for an unknown id', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final steps = _recordSteps(container);

      container
          .read(overviewViewModelProvider.notifier)
          .openBudget('00000000-0000-4000-8000-000000000000');

      expect(steps.steps, isEmpty);
    });
  });

  group('entry rows', () {
    test('recent rows carry their entry id', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));

      final recent = OverviewSnapshot(container).recent.valueOrNull!;

      expect(
        recent.singleWhere((row) => row.title == 'Shop run').entryId,
        entryID(3),
      );
    });

    test('openEntry emits an entry request for an active entry', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final steps = _recordSteps(container);

      container.read(overviewViewModelProvider.notifier).openEntry(entryID(3));

      final requested = steps.single as OverviewEntryRequested;
      expect(requested.entryId, entryID(3));
    });

    test('openEntry emits nothing for an unknown id', () async {
      final container = await _keptContainer(Ledger(state: defaultState()));
      final steps = _recordSteps(container);

      container.read(overviewViewModelProvider.notifier).openEntry(entryID(99));

      expect(steps.steps, isEmpty);
    });

    test('openEntry emits nothing for an archived entry', () async {
      final ledger = Ledger(state: defaultState());
      final container = await _keptContainer(ledger);
      ledger.commands.archiveEntry(entryID(3));
      await settleAnalysis(container, ledger);
      final steps = _recordSteps(container);

      container.read(overviewViewModelProvider.notifier).openEntry(entryID(3));

      expect(steps.steps, isEmpty);
    });
  });
}
