import 'package:domain/domain.dart';
import 'package:test_support/test_support.dart';

import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/plans_robot.dart';
import '../support/robots/transactions_robot.dart';
import '../support/seed.dart';

const _name = 'Flow gym';

void planFlows() {
  flowTest(
    'plan-month-end',
    'keeps the month end',
    _monthEnd,
    now: localDateTime(2026, 3, 31, 12),
  );
  flowTest('plan-occurrence', 'a deleted one stays deleted', _deleted);
  flowTest('plan-occurrence-edit', 'keeps the edited amount', _edited);
  flowTest('plan-edit', 'changes later occurrences', _edit);
  flowTest('plan-delete', 'generates nothing afterwards', _remove);
}

Future<void> _addPlan(FlowApp app) => TransactionsRobot(app).addEntry(
  name: _name,
  amount: '30',
  category: 'Dining',
  account: checkingAccount,
  repeat: 'Every month',
);

Future<void> _monthEnd(FlowApp app) async {
  await _addPlan(app);

  app.now = localDateTime(2026, 5, 31, 12);
  await app.relaunch();

  expect(app.ledger.datesOf(_name), [
    DateTime.utc(2026, 3, 31),
    DateTime.utc(2026, 4, 30),
    DateTime.utc(2026, 5, 31),
  ]);
}

Future<void> _deleted(FlowApp app) async {
  await _addPlan(app);
  final generated = app.ledger.entryNamed(_name);

  await TransactionsRobot(app).swipeAwayEntry(generated.id);

  await app.advanceTo(localDateTime(2026, 3, 16, 12));
  await app.relaunch();
  expect(app.ledger.entriesNamed(_name), isEmpty);
}

Future<void> _edited(FlowApp app) async {
  final transactions = TransactionsRobot(app);
  await _addPlan(app);

  await transactions.openEntry(_name);
  await transactions.enterAmount('31');
  await transactions.updateEntry();

  await app.advanceTo(localDateTime(2026, 3, 16, 12));
  await app.relaunch();
  final amounts = app.ledger.entriesNamed(_name).map((entry) => entry.amount);
  expect(amounts, [Decimal.fromInt(-31)]);
}

Future<void> _openPlan(PlansRobot plans, FlowApp app) async {
  final plan = app.ledger.state.plans.values
      .where((plan) => plan.template.name == _name)
      .single;
  await plans.openPlan(plan.id);
}

Future<void> _edit(FlowApp app) async {
  final plans = PlansRobot(app);
  await _addPlan(app);
  await _openPlan(plans, app);
  await plans.changeAmount('45');

  app.now = localDateTime(2026, 4, 15, 12);
  await app.relaunch();

  final amounts = {
    for (final entry in app.ledger.entriesNamed(_name))
      entry.date: entry.amount,
  };
  expect(amounts, {
    DateTime.utc(2026, 3, 15): Decimal.fromInt(-30),
    DateTime.utc(2026, 4, 15): Decimal.fromInt(-45),
  });
}

Future<void> _remove(FlowApp app) async {
  final plans = PlansRobot(app);
  await _addPlan(app);
  await _openPlan(plans, app);
  await plans.deletePlan();

  app.now = localDateTime(2026, 5, 16, 12);
  await app.relaunch();

  expect(app.ledger.datesOf(_name), [DateTime.utc(2026, 3, 15)]);
  final names = app.ledger.state.plans.values.map((plan) => plan.template.name);
  expect(names, isNot(contains(_name)));
}
