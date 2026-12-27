import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/robots/overview_robot.dart';
import '../support/robots/settings_robot.dart';

void preferenceFlows() {
  flowTest('scan-setting', 'stays off', _scanSetting);
  flowTest('overview-edit', 'keeps the new order', _overview);
}

Future<void> _scanSetting(FlowApp app) async {
  final settings = SettingsRobot(app);
  await settings.toggleScanStrip();

  await app.verifyAcrossRelaunch(settings.expectScanStripOff);
}

Future<void> _overview(FlowApp app) async {
  final initial = app.displayPreferences;

  await OverviewRobot(app).moveSecondWidgetDown();

  final chosen = app.displayPreferences;
  expect(chosen.overviewWidgets, isNot(initial.overviewWidgets));
  await app.relaunch();
  expect(app.displayPreferences, chosen);
}
