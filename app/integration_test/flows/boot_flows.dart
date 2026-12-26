import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../support/flow_app.dart';
import '../support/flow_test.dart';
import '../support/robots/app_robot.dart';
import '../support/settle.dart';

void bootFlows() {
  flowTest('boot-failure', 'recovers on retry', _recover);
}

Future<void> _recover(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await app.background();
  await app.close();
  await app.resume();
  final good = app.databaseFile.readAsBytesSync();
  app.databaseFile.writeAsBytesSync(utf8.encode('not a database ' * 100));

  await app.launch();
  await tester.waitFor(robot.shownText("Couldn't load your data"));

  app.databaseFile.writeAsBytesSync(good);
  await robot.tapText('Try again');

  expect(app.ledger.state.entries, isNotEmpty);
  await robot.open('History');
}
