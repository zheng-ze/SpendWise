import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_mapping.dart';
import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_view_model.dart';

import '../../../support/ledger_overrides.dart';

const _checkingID = '11111111-1111-4111-8111-111111111111';
final _today = DateTime.utc(2026, 10, 3);
final _nextDay = DateTime.utc(2026, 10, 4);

RecurringPlan _plan(String name, {String sourceID = _checkingID}) =>
    RecurringPlan(
      template: EntryTemplate(
        amount: Decimal.parse('-20'),
        name: name,
        sourceID: sourceID,
      ),
      frequency: RecurrenceFrequency.monthly,
      anchor: DateTime.utc(2026, 10, 20),
      lastResolvedDate: DateTime.utc(2026, 10),
    );

Ledger _ledger({
  required List<RecurringPlan> plans,
  AccountType type = AccountType.checking,
}) {
  final state = LedgerState();
  final account = Account(id: _checkingID, name: 'Main', type: type);
  state.addAccount(account);
  plans.forEach(state.addPlan);
  return Ledger(state: state);
}

({ProviderContainer container, void Function(DateTime) setNow}) _setup(
  Ledger ledger,
) {
  var now = _today;
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverrides(ledger),
      ...analysisOverrides(),
      analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
      clockProvider.overrideWithValue(() => now),
    ],
  );
  addTearDown(container.dispose);
  container.listen(plansCashFlowViewModelProvider, (_, _) {});
  void setNow(DateTime value) {
    now = value;
    container.invalidate(todayProvider);
  }

  return (container: container, setNow: setNow);
}

PlansCashFlowTileView? _tile(ProviderContainer container) =>
    container.read(plansCashFlowViewModelProvider).requireValue;

void main() {
  test('shows the tile for a spendable account and a plan', () {
    final plan = _plan('Gym');
    final setup = _setup(_ledger(plans: [plan]));

    final tile = _tile(setup.container);

    expect(tile, isNotNull);
    expect(tile!.rows.map((row) => row.name), ['Gym']);
  });

  test('hides the tile when the last plan is deleted', () async {
    final plan = _plan('Gym');
    final ledger = _ledger(plans: [plan]);
    final setup = _setup(ledger);

    ledger.commands.deletePlan(plan.id);
    await setup.container.pump();

    expect(_tile(setup.container), isNull);
  });

  test('hides the tile when no spendable account exists', () {
    final plan = _plan('Gym');
    final setup = _setup(_ledger(plans: [plan], type: AccountType.card));

    expect(_tile(setup.container), isNull);
  });

  test('adds a row when a second plan is added', () async {
    final ledger = _ledger(plans: [_plan('Gym')]);
    final setup = _setup(ledger);

    ledger.commands.addPlan(_plan('Rent'));
    await setup.container.pump();

    final names = _tile(setup.container)!.rows.map((row) => row.name);
    expect(names, unorderedEquals(['Gym', 'Rent']));
  });

  test('recomputes when the day changes', () async {
    final setup = _setup(_ledger(plans: [_plan('Gym')]));
    final before = _tile(setup.container)!;

    setup.setNow(_nextDay);
    await setup.container.pump();

    final after = _tile(setup.container)!;
    expect(after.subLine, isNot(before.subLine));
  });
}
