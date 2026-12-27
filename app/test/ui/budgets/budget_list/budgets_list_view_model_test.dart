import 'dart:async';

import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/chart_colours_provider.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_list_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';
import 'package:spendwise/ui/common/budgets/budget_list_cards.dart';
import 'package:test_support/test_support.dart';

import '../../../ledger/analysis_pace_fixture.dart';
import '../../../support/fixed_budgets_month_choice.dart';
import '../../../support/forecast_read_queries.dart';
import '../../../support/ledger_overrides.dart';
import '../../../support/step_recorder.dart';

void main() {
  Decimal dec(String value) => Decimal.parse(value);

  final account = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Checking',
    type: AccountType.checking,
  );

  final food = TransactionCategory(
    id: 'c0000000-0000-0000-0000-000000000001',
    name: 'Food',
    kind: CategoryKind.expense,
    colorHex: '#00AA00',
    includeInAnalysis: true,
    parentID: null,
    symbol: 'restaurant',
  );

  final hawker = TransactionCategory(
    id: 'c0000000-0000-0000-0000-000000000002',
    name: 'Hawker',
    kind: CategoryKind.expense,
    colorHex: '#00BB00',
    includeInAnalysis: true,
    parentID: food.id,
    symbol: 'set_meal',
  );

  Budget budget({
    required String id,
    String? categoryID,
    String amount = '100',
  }) {
    return Budget(id: id, categoryID: categoryID, limit: dec(amount));
  }

  Ledger buildLedger({Map<String, Budget> budgets = const {}}) {
    return Ledger(
      state: LedgerState(
        moneySources: {account.id: MoneySource.account(account)},
        categories: {food.id: food, hawker.id: hawker},
        budgets: budgets,
      ),
    );
  }

  ProviderContainer buildContainer(Ledger ledger) {
    final container = ProviderContainer(
      overrides: [
        ...ledgerOverrides(ledger),
        chartColoursProvider.overrideWithValue(ChartColours.categoryColours),
        ...analysisBindings(),
        analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
        todayProvider.overrideWithValue(DateTime.utc(2026, 3, 3)),
        budgetsMonthChoiceProvider.overrideWith(
          () => FixedBudgetsMonthChoice(DateTime.utc(2026, 3)),
        ),
      ],
    )..listen(budgetsListViewModelProvider, (_, _) {});
    addTearDown(container.dispose);
    return container;
  }

  test('requestBudgetDetail selects without emitting a step', () async {
    final container = buildContainer(buildLedger());
    await container.read(budgetsListViewModelProvider.future);
    final viewModel = container.read(budgetsListViewModelProvider.notifier);
    final recorder = StepRecorder<BudgetsStep>(viewModel);

    viewModel.requestBudgetDetail('b1');

    expect(recorder.steps, isEmpty);
    expect(container.read(selectedBudgetProvider), 'b1');
  });

  test('reselecting the same budget keeps the selection', () async {
    final first = budget(id: 'b1');
    final second = budget(categoryID: food.id, id: 'b2');
    final container = buildContainer(
      buildLedger(budgets: {first.id: first, second.id: second}),
    );
    await container.read(budgetsListViewModelProvider.future);
    final viewModel = container.read(budgetsListViewModelProvider.notifier)
      ..requestBudgetDetail(first.id);
    final selected = container.read(selectedBudgetProvider);
    expect(
      container
          .read(budgetsListViewModelProvider)
          .requireValue
          .selectedBudgetID,
      first.id,
    );

    viewModel.requestBudgetDetail(first.id);
    expect(container.read(selectedBudgetProvider), selected);

    viewModel.requestBudgetDetail(second.id);
    expect(
      container
          .read(budgetsListViewModelProvider)
          .requireValue
          .selectedBudgetID,
      second.id,
    );
  });

  test('selection survives the initial loading state until cleared', () async {
    final pending = Completer<List<AnalysisItem>>();
    final overall = budget(id: 'b1');
    final ledger = buildLedger(budgets: {overall.id: overall});
    final container = ProviderContainer(
      overrides: [
        ...ledgerOverrides(ledger),
        chartColoursProvider.overrideWithValue(ChartColours.categoryColours),
        ...analysisBindings(),
        analysisComputeRunnerProvider.overrideWithValue((_) => pending.future),
      ],
    );
    addTearDown(container.dispose);
    await container.read(budgetsListViewModelProvider.future);

    container
        .read(budgetsListViewModelProvider.notifier)
        .requestBudgetDetail(overall.id);
    final loading = container.read(budgetsListViewModelProvider).requireValue;
    expect(loading.overview, isNull);
    expect(loading.error, isNull);
    expect(loading.selectedBudgetID, overall.id);

    container.read(selectedBudgetProvider.notifier).clear();
    expect(
      container
          .read(budgetsListViewModelProvider)
          .requireValue
          .selectedBudgetID,
      isNull,
    );
  });

  test('selection survives refresh failure and retry until cleared', () async {
    var fail = false;
    final reason = StateError('Data unavailable');
    final overall = budget(id: 'b1');
    final ledger = buildLedger(budgets: {overall.id: overall});
    final container = ProviderContainer(
      overrides: [
        ...ledgerOverrides(ledger),
        chartColoursProvider.overrideWithValue(ChartColours.categoryColours),
        ...analysisBindings(),
        analysisComputeRunnerProvider.overrideWithValue((state) async {
          if (fail) throw reason;
          final result = await syncComputeRunner(state);
          return result;
        }),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      budgetsListViewModelProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);
    final cache = container.read(ledgerSessionProvider)!.analysisCache;
    await cache.refresh(ledger.state, sourceRevision: ledger.revision);
    await container.pump();
    final viewModel = container.read(budgetsListViewModelProvider.notifier)
      ..requestBudgetDetail(overall.id);

    fail = true;
    ledger.commands.updateBudgetLimit(overall.id, dec('200'));
    await cache.refresh(ledger.state, sourceRevision: ledger.revision);
    await container.pump();
    final failed = container.read(budgetsListViewModelProvider).requireValue;
    expect(failed.error, same(reason));
    expect(failed.selectedBudgetID, overall.id);

    fail = false;
    viewModel.retry();
    await cache.refresh(ledger.state, sourceRevision: ledger.revision);
    await container.pump();
    expect(
      container
          .read(budgetsListViewModelProvider)
          .requireValue
          .selectedBudgetID,
      overall.id,
    );

    container.read(selectedBudgetProvider.notifier).clear();
    await container.pump();
    expect(
      container
          .read(budgetsListViewModelProvider)
          .requireValue
          .selectedBudgetID,
      isNull,
    );
  });

  test('requestNewBudget emits BudgetFormRequested', () async {
    final container = buildContainer(buildLedger());
    await container.read(budgetsListViewModelProvider.future);
    final viewModel = container.read(budgetsListViewModelProvider.notifier);
    final recorder = StepRecorder<BudgetsStep>(viewModel);

    viewModel.requestNewBudget();

    expect(recorder.single, isA<BudgetFormRequested>());
  });

  test('a data refresh emits no step', () async {
    final ledger = buildLedger();
    final container = buildContainer(ledger);
    await container.read(budgetsListViewModelProvider.future);
    final viewModel = container.read(budgetsListViewModelProvider.notifier);
    final recorder = StepRecorder<BudgetsStep>(viewModel);

    ledger.commands.addBudget(null, dec('100'));
    await container.read(budgetsListViewModelProvider.future);

    expect(recorder.steps, isEmpty);
  });

  test('requestNewBudget without a listener does not throw and a later '
      'listener receives nothing', () async {
    final container = buildContainer(buildLedger());
    await container.read(budgetsListViewModelProvider.future);
    final viewModel = container.read(budgetsListViewModelProvider.notifier)
      ..requestNewBudget();
    final recorder = StepRecorder<BudgetsStep>(viewModel);

    expect(recorder.steps, isEmpty);
  });

  test(
    'overview ranks utilization and excludes child limits from cap',
    () async {
      final parent = budget(categoryID: food.id, id: 'b1');
      final child = budget(categoryID: hawker.id, id: 'b2', amount: '50');
      final entry = Entry(
        amount: dec('-80'),
        name: 'Lunch',
        sourceID: account.id,
        categoryID: hawker.id,
        date: DateTime.utc(2026, 3),
      );
      final state = LedgerState(
        moneySources: {account.id: MoneySource.account(account)},
        categories: {food.id: food, hawker.id: hawker},
        budgets: {child.id: child, parent.id: parent},
        entries: {entry.id: entry},
      );
      final ledger = Ledger(state: state);
      final container = buildContainer(ledger);
      await container
          .read(ledgerSessionProvider)!
          .analysisCache
          .refresh(ledger.state, sourceRevision: ledger.revision);
      final result = await container.read(budgetsListViewModelProvider.future);
      expect(result.overview!.allSpending.cap, dec('100'));
      expect(result.overview!.allSpending.spent, dec('80'));
      expect(result.overview!.categoryBudgets.map((row) => row.budgetID), [
        'b2',
        'b1',
      ]);
      expect(result.overview!.allSpending.allowance, isNotNull);
      expect(result.cards.first.overLimit, isTrue);
      expect(result.cards.first.marks.fill, 1.0);
      expect(result.cards.first.marks.limitLine, 0.625);
      expect(result.cards.first.marks.forecastLine, isNull);
      expect(
        result.summary?.allowance,
        budgetAllowanceNote(result.overview!.allSpending.allowance),
      );
      expect(result.summary?.allowance?.over, isFalse);
      container.read(budgetsMonthChoiceProvider.notifier).value = DateTime.utc(
        2026,
        4,
      );
      await container.pump();
      final april = container.read(budgetsListViewModelProvider).requireValue;
      expect(april.overview!.allSpending.spent, Decimal.zero);
      expect(april.summary?.allowance, isNull);
    },
  );

  test('summary allowance is Over budget when spend passes the cap', () async {
    final parent = budget(categoryID: food.id, id: 'b1');
    final entry = Entry(
      amount: dec('-101'),
      name: 'Feast',
      sourceID: account.id,
      categoryID: food.id,
      date: DateTime.utc(2026, 3),
    );
    final state = LedgerState(
      moneySources: {account.id: MoneySource.account(account)},
      categories: {food.id: food, hawker.id: hawker},
      budgets: {parent.id: parent},
      entries: {entry.id: entry},
    );
    final ledger = Ledger(state: state);
    final container = buildContainer(ledger);
    await container
        .read(ledgerSessionProvider)!
        .analysisCache
        .refresh(ledger.state, sourceRevision: ledger.revision);
    final result = await container.read(budgetsListViewModelProvider.future);
    expect(result.summary?.allowance, (text: 'Over budget', over: true));
  });

  test('initial query stays loading until computation completes', () async {
    final pending = Completer<List<AnalysisItem>>();
    final ledger = buildLedger();
    final container = ProviderContainer(
      overrides: [
        ...ledgerOverrides(ledger),
        chartColoursProvider.overrideWithValue(ChartColours.categoryColours),
        ...analysisBindings(),
        analysisComputeRunnerProvider.overrideWithValue((_) => pending.future),
      ],
    );
    addTearDown(container.dispose);
    final initial = await container.read(budgetsListViewModelProvider.future);
    expect(initial.overview, isNull);
    expect(initial.error, isNull);
    pending.complete([]);
    await container
        .read(ledgerSessionProvider)!
        .analysisCache
        .refresh(ledger.state, sourceRevision: ledger.revision);
    await container.pump();
    final ready = container.read(budgetsListViewModelProvider).requireValue;
    expect(ready.error, isNull);
    expect(ready.overview!.hasBudgets, isFalse);
  });

  test('refresh failure retains coherent amounts and retry recovers', () async {
    var fail = false;
    final reason = StateError('Data unavailable');
    final overall = budget(id: 'b1');
    final ledger = buildLedger(budgets: {overall.id: overall});
    final container = ProviderContainer(
      overrides: [
        ...ledgerOverrides(ledger),
        chartColoursProvider.overrideWithValue(ChartColours.categoryColours),
        ...analysisBindings(),
        analysisComputeRunnerProvider.overrideWithValue((state) async {
          if (fail) throw reason;
          final result = await syncComputeRunner(state);
          return result;
        }),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      budgetsListViewModelProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);
    final cache = container.read(ledgerSessionProvider)!.analysisCache;
    await cache.refresh(ledger.state, sourceRevision: ledger.revision);
    await container.pump();
    expect(
      container
          .read(budgetsListViewModelProvider)
          .requireValue
          .overview!
          .allSpending
          .cap,
      dec('100'),
    );
    fail = true;
    ledger.commands.updateBudgetLimit(overall.id, dec('200'));
    await cache.refresh(ledger.state, sourceRevision: ledger.revision);
    await container.pump();
    final failed = container.read(budgetsListViewModelProvider).requireValue;
    expect(failed.error, same(reason));
    expect(failed.overview!.allSpending.cap, dec('100'));
    fail = false;
    container.read(budgetsListViewModelProvider.notifier).retry();
    await cache.refresh(ledger.state, sourceRevision: ledger.revision);
    await container.pump();
    final recovered = container.read(budgetsListViewModelProvider).requireValue;
    expect(recovered.error, isNull);
    expect(recovered.overview!.allSpending.cap, dec('200'));
  });

  Ledger paceLedger() {
    final ledger = Ledger();
    addPaceHistoryToLedger(ledger);
    ledger.commands.addBudget(paceCategoryIDs[paceDining], paceDiningLimit);
    ledger.commands.addBudget(
      paceCategoryIDs[paceGroceries],
      paceGroceriesLimit,
    );
    ledger.commands.addBudget(
      paceCategoryIDs[paceTransport],
      paceTransportLimit,
    );
    return ledger;
  }

  Ledger paceLedgerWithoutHistory() {
    final ledger = Ledger();
    final account = Account(
      id: paceAccountID,
      name: 'Checking',
      type: AccountType.checking,
    );
    final dining = testCategory(
      id: paceCategoryIDs[paceDining],
      name: paceDining,
    );
    ledger.commands.addAccount(account);
    ledger.commands.addCategory(dining);
    ledger.commands.addBudget(dining.id, paceDiningLimit);
    return ledger;
  }

  Future<BudgetsListViewState> paceState(
    Ledger ledger, {
    DateTime? month,
    ForecastReadTransform? forecastRead,
  }) async {
    final container = ProviderContainer(
      overrides: [
        ...ledgerOverrides(ledger),
        chartColoursProvider.overrideWithValue(ChartColours.categoryColours),
        analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
        todayProvider.overrideWithValue(paceToday),
        budgetsMonthChoiceProvider.overrideWith(
          () => FixedBudgetsMonthChoice(month),
        ),
        if (forecastRead == null)
          ...analysisBindings()
        else
          ...analysisBindings(notifier: forecastReadNotifier(forecastRead)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(budgetsListViewModelProvider, (_, _) {});
    await container
        .read(ledgerSessionProvider)!
        .analysisCache
        .refresh(ledger.state, sourceRevision: ledger.revision);
    await container.pump();
    return container.read(budgetsListViewModelProvider).requireValue;
  }

  BudgetListCard cardNamed(BudgetsListViewState state, String name) =>
      state.cards.firstWhere((card) => card.name == name);

  test('rows get forecasts matched by budget id', () async {
    final state = await paceState(paceLedger());

    expect(
      cardNamed(state, paceDining).forecast?.chip,
      r'Over by S$98.15 at this pace',
    );
    expect(cardNamed(state, paceGroceries).forecast?.chip, 'On pace');
    expect(
      cardNamed(state, paceTransport).forecast?.chip,
      r'Over by S$11.07 at this pace',
    );
  });

  test('the summary carries the All spending forecast and legend', () async {
    final state = await paceState(paceLedger());

    expect(state.summary?.forecast?.chip, r'Over by S$7.30 at this pace');
    expect(state.summary?.showsForecastLegend, isTrue);
    expect(state.summary?.legendForecast, isTrue);
    expect(state.summary?.legendLimit, isTrue);
    expect(state.summary?.marks?.forecastLine, isNotNull);
  });

  test('a month other than the current one has no forecast parts', () async {
    final state = await paceState(paceLedger(), month: DateTime.utc(2026, 9));

    expect(state.forecasts, isNull);
    expect(state.cards.every((card) => card.forecast == null), isTrue);
    expect(state.summary?.forecast, isNull);
    expect(state.summary?.showsForecastLegend, isFalse);
    expect(state.summary?.legendForecast, isFalse);
    expect(state.summary?.legendLimit, isFalse);
  });

  test('without a baseline rows keep the allowance but no forecast', () async {
    final state = await paceState(paceLedgerWithoutHistory());

    final dining = cardNamed(state, paceDining);
    expect(dining.forecast, isNull);
    expect(dining.allowance?.over, isFalse);
    expect(dining.allowance, isNotNull);
    expect(state.summary?.forecast, isNull);
    expect(state.summary?.showsForecastLegend, isFalse);
  });

  test('Over budget comes from whole-month spend, the chip from the '
      'projection', () async {
    final ledger = paceLedger();
    ledger.commands.addEntry(
      testEntry(
        sourceID: paceAccountID,
        amount: dec('-200'),
        categoryID: paceCategoryIDs[paceTransport],
        date: DateTime.utc(2026, 10, 20),
      ),
    );

    final state = await paceState(ledger);

    final transport = cardNamed(state, paceTransport);
    expect(transport.allowance, (text: 'Over budget', over: true));
    expect(transport.forecast?.chip, r'Over by S$11.07 at this pace');
  });

  test('a forecast-only failure in the current month surfaces', () async {
    final reason = StateError('forecast unavailable');

    final state = await paceState(
      paceLedger(),
      forecastRead: (_) => forecastReadFailed(reason),
    );

    expect(state.error, same(reason));
    expect(state.overview, isNotNull);
  });

  test('a forecast-only failure in a past month stays hidden', () async {
    final state = await paceState(
      paceLedger(),
      month: DateTime.utc(2026, 9),
      forecastRead: (_) =>
          forecastReadFailed(StateError('forecast unavailable')),
    );

    expect(state.error, isNull);
    expect(state.overview, isNotNull);
  });

  test('a forecast older than the budgets read is not shown', () async {
    final state = await paceState(
      paceLedger(),
      forecastRead: (real) =>
          forecastReadStamped(real, real.sourceRevision! - 1),
    );

    expect(state.overview, isNotNull);
    expect(state.forecasts, isNull);
    expect(state.cards.every((card) => card.forecast == null), isTrue);
    expect(state.summary?.forecast, isNull);
  });
}
