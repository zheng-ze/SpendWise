import 'dart:convert';

import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/robots/boot_robot.dart';
import '../support/robots/navigation_robot.dart';

void bootFlows() {
  flowTest('boot-failure', 'recovers on retry', _recover);
}

Future<void> _recover(FlowApp app) async {
  final boot = BootRobot(app);
  await app.background();
  await app.close();
  await app.resume();
  final good = app.databaseFile.readAsBytesSync();
  app.databaseFile.writeAsBytesSync(utf8.encode('not a database ' * 100));

  await app.launch();
  await boot.expectLoadFailure();

  app.databaseFile.writeAsBytesSync(good);
  await boot.retry();

  expect(app.ledger.state.entries, isNotEmpty);
  await NavigationRobot(app).openHistory();
}
