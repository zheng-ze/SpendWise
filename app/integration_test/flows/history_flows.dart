import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/flow_app.dart';
import '../support/flow_test.dart';
import '../support/robots/app_robot.dart';
import '../support/robots/entry_robot.dart';
import '../support/settle.dart';

const _name = 'Flow calendar coffee';

void historyFlows() {
  flowTest('history-calendar', 'shows the saved day', _calendar);
  flowTest('trends', 'opens a category from History', _trends);
}

Future<void> _addCoffee(AppRobot robot) => robot.addEntry(
  name: _name,
  amount: '7',
  category: 'Dining',
  account: 'DBS Checking',
);

Future<void> _calendar(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await _addCoffee(robot);

  await app.verifyAcrossRelaunch(() async {
    await robot.open('History');
    await robot.tapText('Calendar');
    await tester.waitFor(robot.shownText(_name));
    await robot.tap(find.byIcon(Icons.chevron_left).first);
    await tester.waitFor(robot.shownText('Feb 2026'));
    expect(robot.shownText(_name), findsNothing);
    await robot.tap(find.byIcon(Icons.chevron_right).first);
    await tester.waitFor(robot.shownText(_name));
    await robot.tapText('List');
  });
}

Future<void> _trends(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await _addCoffee(robot);
  await app.relaunch();

  await robot.open('History');
  await robot.tapText('See more detail');
  await tester.waitFor(robot.shownText('Trends'));
  await robot.tapText('Dining');
  await robot.scrollTo(robot.shownText(_name));
}
