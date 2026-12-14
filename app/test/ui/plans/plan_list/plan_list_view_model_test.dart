import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/plans/plan_list/plan_attention.dart';
import 'package:spendwise/ui/plans/plan_list/plan_list_view_model.dart';
import 'package:spendwise/ui/plans/plan_list/plan_selection.dart';

import '../../../support/step_recorder.dart';

void main() {
  Decimal dec(String value) => Decimal.parse(value);

  final source = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Wallet',
    type: AccountType.cash,
  );

  RecurringPlan plan({
    required String name,
    required RecurrenceFrequency frequency,
    required DateTime anchor,
    DateTime? endDate,
    String amount = '-10',
    String? destinationID,
  }) {
    return RecurringPlan(
      template: EntryTemplate(
        amount: dec(amount),
        name: name,
        sourceID: source.id,
        destinationID: destinationID,
      ),
      frequency: frequency,
      anchor: anchor,
      endDate: endDate,
      lastResolvedDate: anchor.subtract(const Duration(days: 1)),
    );
  }

  RecurringPlan endedPlan(String name) => plan(
    name: name,
    frequency: RecurrenceFrequency.monthly,
    anchor: DateTime.utc(2025, 12, 20),
    endDate: DateTime.utc(2026, 1, 10),
  );

  LedgerState buildState(List<RecurringPlan> plans) {
    return LedgerState(
      moneySources: {source.id: MoneySource.account(source)},
      plans: {for (final p in plans) p.id: p},
    );
  }

  Ledger buildLedger(List<RecurringPlan> plans) =>
      Ledger(state: buildState(plans));

  ProviderContainer buildContainer(Ledger ledger, {DateTime Function()? now}) {
    final container = ProviderContainer(
      overrides: [
        ledgerProvider.overrideWithValue(ledger),
        if (now != null) clockProvider.overrideWithValue(now),
      ],
    );
    addTearDown(container.dispose);
    container.listen(planListViewModelProvider, (previous, next) {});
    return container;
  }

  group('sortedPlans', () {
    final now = DateTime.utc(2026, 1, 1);

    test('ended plans sort after every plan with a next occurrence', () {
      final ended = endedPlan('Zeta ended');
      final live = plan(
        name: 'Alpha live',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 3, 1),
      );

      final result = sortedPlans([ended, live], now);

      expect(result.map((p) => p.template.name), ['Alpha live', 'Zeta ended']);
    });

    test('two ended plans tiebreak by name', () {
      final b = endedPlan('Bravo ended');
      final a = endedPlan('Alpha ended');

      final result = sortedPlans([b, a], now);

      expect(result.map((p) => p.template.name), [
        'Alpha ended',
        'Bravo ended',
      ]);
    });

    test('two plans sharing the same next occurrence tiebreak by name', () {
      final anchor = DateTime.utc(2026, 2, 1);
      final b = plan(
        name: 'Bravo live',
        frequency: RecurrenceFrequency.monthly,
        anchor: anchor,
      );
      final a = plan(
        name: 'Alpha live',
        frequency: RecurrenceFrequency.monthly,
        anchor: anchor,
      );

      final result = sortedPlans([b, a], now);

      expect(result.map((p) => p.template.name), ['Alpha live', 'Bravo live']);
    });

    test('a plan due sooner sorts before one due later', () {
      final later = plan(
        name: 'Later',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 6, 1),
      );
      final sooner = plan(
        name: 'Sooner',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 1, 15),
      );

      final result = sortedPlans([later, sooner], now);

      expect(result.map((p) => p.template.name), ['Sooner', 'Later']);
    });
  });

  group('PlanListNotifier', () {
    final clockToday = DateTime.utc(2026, 1, 1);
    final target = Account(
      id: 'a0000000-0000-0000-0000-000000000002',
      name: 'Savings',
      type: AccountType.savings,
    );

    PlanListViewState read(ProviderContainer container) =>
        container.read(planListViewModelProvider).requireValue;

    test('an expense plan projects date, caption and signed amount', () {
      final rent = plan(
        name: 'Rent',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 1, 5),
      );
      final container = buildContainer(
        buildLedger([rent]),
        now: () => clockToday,
      );

      final row = read(container).rows.single;

      expect(row.name, 'Rent');
      expect(row.nextDate, (day: '5', month: 'Jan'));
      expect(row.caption, 'Every month / Wallet');
      expect(row.amount, '-10.00');
      expect(row.kind, AmountKind.expense);
    });

    test('an income plan projects a plus-signed income amount', () {
      final salary = plan(
        name: 'Salary',
        frequency: RecurrenceFrequency.biweekly,
        anchor: DateTime.utc(2026, 1, 9),
        amount: '3000',
      );
      final container = buildContainer(
        buildLedger([salary]),
        now: () => clockToday,
      );

      final row = read(container).rows.single;

      expect(row.amount, '+3,000.00');
      expect(row.kind, AmountKind.income);
      expect(row.caption, 'Every two weeks / Wallet');
    });

    test('a plan with a destination is a transfer without a sign', () {
      final move = plan(
        name: 'To savings',
        frequency: RecurrenceFrequency.quarterly,
        anchor: DateTime.utc(2026, 1, 9),
        amount: '-500',
        destinationID: target.id,
      );
      final ledger = Ledger(
        state: LedgerState(
          moneySources: {
            source.id: MoneySource.account(source),
            target.id: MoneySource.account(target),
          },
          plans: {move.id: move},
        ),
      );
      final container = buildContainer(ledger, now: () => clockToday);

      final row = read(container).rows.single;

      expect(row.amount, '500.00');
      expect(row.kind, AmountKind.transfer);
      expect(row.caption, 'Every three months / Wallet');
    });

    test('an ended plan has no date, and sorts last', () {
      final ended = endedPlan('Aardvark');
      final live = plan(
        name: 'Zebra',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 3, 1),
      );
      final container = buildContainer(
        buildLedger([ended, live]),
        now: () => clockToday,
      );

      final rows = read(container).rows;

      expect(rows.map((r) => r.id), [live.id, ended.id]);
      expect(rows.last.nextDate, isNull);
      expect(rows.first.nextDate, isNotNull);
    });

    test('the count label is singular for one plan and plural otherwise', () {
      expect(planCountLabel(1), '1 plan');
      expect(planCountLabel(2), '2 plans');
      expect(planCountLabel(0), '0 plans');
    });

    test('selectPlan sets the selected plan in state and provider', () {
      final one = plan(
        name: 'One',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 2, 1),
      );
      final container = buildContainer(buildLedger([one]));
      final viewModel = container.read(planListViewModelProvider.notifier);

      viewModel.selectPlan(one.id);

      expect(container.read(selectedPlanProvider), one.id);
    });

    test('a ledger change refreshes the rows', () {
      final first = plan(
        name: 'First',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 2, 1),
      );
      final second = plan(
        name: 'Second',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 2, 2),
      );
      final ledger = buildLedger([first, second]);
      final container = buildContainer(ledger);

      ledger.commands.deletePlan(second.id);

      expect(read(container).rows.map((r) => r.id), [first.id]);
      expect(read(container).countLabel, '1 plan');
    });

    test('advancing today refreshes the next-occurrence order', () {
      var now = DateTime.utc(2026, 1, 1);
      final early = plan(
        name: 'Early',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 1, 5),
      );
      final late = plan(
        name: 'Late',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 1, 20),
      );
      final container = buildContainer(
        buildLedger([early, late]),
        now: () => now,
      );
      final before = read(container);

      now = DateTime.utc(2026, 1, 10);
      container.invalidate(todayProvider);

      final after = read(container);
      expect(before.rows.map((r) => r.id), [early.id, late.id]);
      expect(after.rows.map((r) => r.id), [late.id, early.id]);
    });

    test('an unmounted view model stops listening to the ledger', () async {
      final one = plan(
        name: 'One',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 2, 1),
      );
      final ledger = ListenerTrackingLedger(buildState([one]));
      final container = ProviderContainer(
        overrides: [ledgerProvider.overrideWithValue(ledger)],
      );
      addTearDown(container.dispose);
      final mounted = container.listen(planListViewModelProvider, (_, _) {});
      expect(ledger.isListened, isTrue);

      mounted.close();
      await container.pump();

      expect(ledger.isListened, isFalse);
    });
  });

  group('needs attention', () {
    final pocket = SubPocket(
      id: 'b0000000-0000-0000-0000-000000000001',
      name: 'Bills',
    );
    final category = TransactionCategory(
      id: 'c0000000-0000-0000-0000-000000000001',
      name: 'Rent',
      kind: CategoryKind.expense,
      colorHex: '#888888',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    );
    final feb20 = DateTime.utc(2026, 2, 20);

    RecurringPlan categorized(
      String name, {
      String? sourceID,
      String? categoryID,
    }) {
      return RecurringPlan(
        template: EntryTemplate(
          amount: dec('-10'),
          name: name,
          sourceID: sourceID ?? source.id,
          categoryID: categoryID ?? category.id,
        ),
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 2, 15),
        lastResolvedDate: DateTime.utc(2026, 2, 14),
      );
    }

    Ledger seededLedger(List<RecurringPlan> plans) {
      final ledger = Ledger(state: LedgerState());
      ledger.commands.addAccount(source);
      ledger.commands.addPocket(pocket, source.id);
      ledger.commands.addCategory(category);
      for (final p in plans) {
        ledger.commands.addPlan(p);
      }
      return ledger;
    }

    PlanListViewState read(ProviderContainer container) =>
        container.read(planListViewModelProvider).requireValue;

    PlanListViewModel viewModel(ProviderContainer container) =>
        container.read(planListViewModelProvider.notifier);

    test('notices and the meta appear on blocked rows only', () {
      final blocked = categorized('Rent plan');
      final healthy = plan(
        name: 'Gym',
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 3, 1),
      );
      final ledger = seededLedger([blocked, healthy]);
      ledger.commands.deleteCategory(category.id);
      final container = buildContainer(ledger, now: () => feb20);

      final view = read(container);

      final rows = {for (final r in view.rows) r.id: r};
      expect(rows[blocked.id]!.caption, 'Every month / Needs attention');
      expect(rows[healthy.id]!.caption, 'Every month / Wallet');
      expect(view.notices.map((n) => n.planID), [blocked.id]);
    });

    test('restoring a binned category adds the missed entries', () {
      final rent = categorized('Rent plan');
      final ledger = seededLedger([rent]);
      ledger.commands.deleteCategory(category.id);
      final container = buildContainer(ledger, now: () => feb20);

      viewModel(container)
          .runAttentionAction(rent.id, PlanAttentionAction.restore);

      expect(
        ledger.state.categories[category.id]!.lifecycle,
        LifecycleState.active,
      );
      expect(ledger.state.entries, hasLength(1));
      expect(read(container).notices, isEmpty);
      expect(read(container).rows.single.caption, 'Every month / Wallet');
    });

    test('restoring a binned pocket adds the missed entries', () {
      final bills = categorized('Bills plan', sourceID: pocket.id);
      final ledger = seededLedger([bills]);
      ledger.commands.deletePocket(pocket.id);
      final container = buildContainer(ledger, now: () => feb20);
      expect(read(container).notices, hasLength(1));

      viewModel(container)
          .runAttentionAction(bills.id, PlanAttentionAction.restore);

      expect(
        ledger.state.moneySources[pocket.id]!.lifecycle,
        LifecycleState.active,
      );
      expect(ledger.state.entries, hasLength(1));
      expect(read(container).notices, isEmpty);
    });

    test('restoring a child under a binned parent restores the parent', () {
      final parent = TransactionCategory(
        id: 'c0000000-0000-0000-0000-000000000002',
        name: 'Housing',
        kind: CategoryKind.expense,
        colorHex: '#888888',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      );
      final child = TransactionCategory(
        id: 'c0000000-0000-0000-0000-000000000003',
        name: 'Utilities',
        kind: CategoryKind.expense,
        colorHex: '#888888',
        includeInAnalysis: true,
        parentID: parent.id,
        symbol: 'tag',
      );
      final rent = categorized('Rent plan', categoryID: child.id);
      final ledger = seededLedger([]);
      ledger.commands.addCategory(parent);
      ledger.commands.addCategory(child);
      ledger.commands.addPlan(rent);
      ledger.commands.deleteCategory(child.id);
      ledger.commands.deleteCategory(parent.id);
      final container = buildContainer(ledger, now: () => feb20);

      viewModel(container)
          .runAttentionAction(rent.id, PlanAttentionAction.restore);

      final categories = ledger.state.categories;
      expect(categories[parent.id]!.lifecycle, LifecycleState.active);
      expect(categories[child.id]!.lifecycle, LifecycleState.active);
      expect(ledger.state.entries, hasLength(1));
      expect(read(container).notices, isEmpty);
    });

    StepRecorder<PlanListStep> recordSteps(ProviderContainer container) {
      final notifier = container.read(planListViewModelProvider.notifier);
      final recorder = StepRecorder<PlanListStep>(notifier);
      addTearDown(recorder.close);
      return recorder;
    }

    test('changeCategory emits an edit step with the plan ID', () {
      final rent = categorized('Rent plan');
      final ledger = seededLedger([rent]);
      ledger.commands.deleteCategory(category.id);
      final container = buildContainer(ledger, now: () => feb20);
      final recorder = recordSteps(container);

      viewModel(container)
          .runAttentionAction(rent.id, PlanAttentionAction.changeCategory);

      final step = recorder.single as PlanAttentionEditRequested;
      expect(step.planID, rent.id);
    });

    test('deletePlan action emits a delete step with the plan ID', () {
      final rent = categorized('Rent plan');
      final ledger = seededLedger([rent]);
      ledger.commands.deleteCategory(category.id);
      final container = buildContainer(ledger, now: () => feb20);
      final recorder = recordSteps(container);

      viewModel(container)
          .runAttentionAction(rent.id, PlanAttentionAction.deletePlan);

      final step = recorder.single as PlanAttentionDeleteRequested;
      expect(step.planID, rent.id);
    });

    test('a ledger change emits no step', () {
      final rent = categorized('Rent plan');
      final ledger = seededLedger([rent]);
      final container = buildContainer(ledger, now: () => feb20);
      final recorder = recordSteps(container);

      ledger.commands.addAccount(
        Account(name: 'Extra', type: AccountType.cash),
      );

      expect(recorder.steps, isEmpty);
    });

    test('a step emitted with no listener is dropped without error', () {
      final rent = categorized('Rent plan');
      final ledger = seededLedger([rent]);
      ledger.commands.deleteCategory(category.id);
      final container = buildContainer(ledger, now: () => feb20);

      viewModel(container)
          .runAttentionAction(rent.id, PlanAttentionAction.deletePlan);
      final late = recordSteps(container);

      expect(late.steps, isEmpty);
    });

    test('an action on a plan that is no longer blocked does nothing', () {
      final rent = categorized('Rent plan');
      final ledger = seededLedger([rent]);
      final container = buildContainer(ledger, now: () => feb20);

      final recorder = recordSteps(container);

      viewModel(container)
          .runAttentionAction(rent.id, PlanAttentionAction.deletePlan);
      viewModel(container)
          .runAttentionAction(rent.id, PlanAttentionAction.restore);

      expect(recorder.steps, isEmpty);
      expect(ledger.state.entries, isEmpty);
    });

    test('advancing today recomputes the missed count', () {
      var now = feb20;
      final rent = categorized('Rent plan');
      final ledger = seededLedger([rent]);
      ledger.commands.deleteCategory(category.id);
      final container = buildContainer(ledger, now: () => now);
      final before = read(container).notices.single.title;

      now = DateTime.utc(2026, 3, 20);
      container.invalidate(todayProvider);

      final after = read(container).notices.single.title;
      expect(before, 'Rent plan missed 15 February');
      expect(after, 'Rent plan missed 15 February and 1 more date');
    });

    test('deletePlan removes the plan from the ledger', () {
      final rent = categorized('Rent plan');
      final ledger = seededLedger([rent]);
      final container = buildContainer(ledger, now: () => feb20);

      viewModel(container).deletePlan(rent.id);

      expect(ledger.state.plans, isEmpty);
      expect(read(container).rows, isEmpty);
    });

    test('deletePlan keeps another plan selected and removes only its own', () {
      final rent = categorized('Rent plan');
      final gym = categorized('Gym plan');
      final ledger = seededLedger([rent, gym]);
      final container = buildContainer(ledger, now: () => feb20);
      viewModel(container).selectPlan(gym.id);

      viewModel(container).deletePlan(rent.id);

      expect(container.read(selectedPlanProvider), gym.id);
      expect(ledger.state.plans.keys, [gym.id]);
    });

    test(
      'deletePlan clears the selection when the deleted plan is selected',
      () {
        final rent = categorized('Rent plan');
        final ledger = seededLedger([rent]);
        final container = buildContainer(ledger, now: () => feb20);
        viewModel(container).selectPlan(rent.id);

        viewModel(container).deletePlan(rent.id);

        expect(container.read(selectedPlanProvider), isNull);
      },
    );

    test('deletePlan emits no step', () {
      final rent = categorized('Rent plan');
      final ledger = seededLedger([rent]);
      final container = buildContainer(ledger, now: () => feb20);
      final recorder = recordSteps(container);

      viewModel(container).deletePlan(rent.id);

      expect(recorder.steps, isEmpty);
    });

    test('changeCategory on the second blocked plan targets that plan', () {
      final rent = categorized('Rent plan');
      final gym = categorized('Gym plan');
      final ledger = seededLedger([rent, gym]);
      ledger.commands.deleteCategory(category.id);
      final container = buildContainer(ledger, now: () => feb20);
      final recorder = recordSteps(container);

      viewModel(container)
          .runAttentionAction(gym.id, PlanAttentionAction.changeCategory);

      final step = recorder.single as PlanAttentionEditRequested;
      expect(step.planID, gym.id);
    });
  });
}

class ListenerTrackingLedger extends Ledger {
  ListenerTrackingLedger(LedgerState state) : super(state: state);

  bool get isListened => hasListeners;
}
