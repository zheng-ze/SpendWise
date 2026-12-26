import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/inputs/amount_field.dart';
import 'package:test_support/test_support.dart';

import '../support/flow_app.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/app_robot.dart';
import '../support/robots/entry_robot.dart';
import '../support/settle.dart';

const _name = 'Flow gym';
const _checking = 'DBS Checking';

void planFlows() {
  flowTest('plan-recurrence', 'each occurrence exists once', _recurrence);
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

Future<void> _addPlan(AppRobot robot, String amount) async {
  await robot.startEntry();
  await robot.enterAmount(amount);
  await robot.enterName(_name);
  await robot.choose('category', 'Dining');
  await robot.choose('account', _checking);
  await robot.choose('repeat', 'Every month');
  await robot.saveEntry();
}

List<DateTime> _dates(FlowApp app) =>
    [for (final entry in app.ledger.entriesNamed(_name)) entry.date]..sort();

Future<void> _advanceTo(FlowApp app, DateTime now) async {
  app.now = now;
  await app.background();
  await app.resume();
}

Future<void> _recurrence(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  final march = DateTime.utc(2026, 3, 15);
  final april = DateTime.utc(2026, 4, 15);
  final may = DateTime.utc(2026, 5, 15);

  await _addPlan(robot, '30');
  expect(_dates(app), [march]);

  await _advanceTo(app, localDateTime(2026, 4, 15, 12));
  expect(_dates(app), [march, april]);
  await app.relaunch();
  await app.relaunch();
  expect(_dates(app), [march, april]);

  app.now = localDateTime(2026, 5, 16, 12);
  await app.relaunch();
  await app.relaunch();
  expect(_dates(app), [march, april, may]);
  await robot.searchHistory(_name);
  await tester.waitFor(robot.shownText(_name));
}

Future<void> _monthEnd(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await _addPlan(robot, '30');

  app.now = localDateTime(2026, 5, 31, 12);
  await app.relaunch();

  expect(_dates(app), [
    DateTime.utc(2026, 3, 31),
    DateTime.utc(2026, 4, 30),
    DateTime.utc(2026, 5, 31),
  ]);
}

Future<void> _deleted(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await _addPlan(robot, '30');
  final generated = app.ledger.entryNamed(_name);

  await robot.open('History');
  final row = find.byKey(ValueKey(generated.id));
  await robot.scrollTo(row);
  await robot.swipeLeft(row);
  await robot.confirmDelete();

  await _advanceTo(app, localDateTime(2026, 3, 16, 12));
  await app.relaunch();
  expect(app.ledger.entriesNamed(_name), isEmpty);
}

Future<void> _edited(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await _addPlan(robot, '30');

  await robot.openEntry(_name);
  await robot.enterAmount('31');
  await robot.updateEntry();

  await _advanceTo(app, localDateTime(2026, 3, 16, 12));
  await app.relaunch();
  final amounts = app.ledger.entriesNamed(_name).map((entry) => entry.amount);
  expect(amounts, [Decimal.fromInt(-31)]);
}

Future<void> _openPlan(AppRobot robot, FlowApp app) async {
  final plan = app.ledger.state.plans.values
      .where((plan) => plan.template.name == _name)
      .single;
  await robot.openPlans();
  await robot.tapKey('plan-${plan.id}');
}

Future<void> _edit(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await _addPlan(robot, '30');
  await _openPlan(robot, app);
  await robot.tapText('Edit plan');
  await robot.type(find.byType(AmountField), '45');
  await robot.tapButton('Save plan');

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

Future<void> _remove(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await _addPlan(robot, '30');
  await _openPlan(robot, app);
  await robot.tapText('Delete plan');
  await robot.confirmDelete();

  app.now = localDateTime(2026, 5, 16, 12);
  await app.relaunch();

  expect(_dates(app), [DateTime.utc(2026, 3, 15)]);
  final names = app.ledger.state.plans.values.map((plan) => plan.template.name);
  expect(names, isNot(contains(_name)));
}
