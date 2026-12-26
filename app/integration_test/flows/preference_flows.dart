import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';

import '../support/flow_app.dart';
import '../support/flow_test.dart';
import '../support/robots/app_robot.dart';
import '../support/settle.dart';

const _scanRow = 'Show scan/upload on new entry';
const _dragTime = Duration(milliseconds: 600);
const _pastRow = Offset(0, 20);

void preferenceFlows() {
  flowTest('scan-setting', 'stays off', _scanSetting);
  flowTest('overview-edit', 'keeps the new order', _overview);
}

Future<void> _scanSetting(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await robot.open('Settings');
  await robot.tapText(_scanRow);

  await app.verifyAcrossRelaunch(() async {
    await robot.open('Settings');
    await tester.waitFor(find.byType(Switch));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });
}

Future<void> _overview(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  final initial = app.container.read(displayPreferencesProvider);

  await robot.open('Overview');
  await robot.tapText('Edit Overview');
  final grips = find.byIcon(Icons.drag_indicator);
  await tester.waitFor(grips);
  final from = tester.getCenter(grips.at(1));
  final to = tester.getCenter(grips.at(3)) + _pastRow;
  await tester.timedDragFrom(from, to - from, _dragTime);
  await tester.settle();
  await robot.tapButton('Done');

  final chosen = app.container.read(displayPreferencesProvider);
  expect(chosen.overviewWidgets, isNot(initial.overviewWidgets));
  await app.relaunch();
  expect(app.container.read(displayPreferencesProvider), chosen);
}
