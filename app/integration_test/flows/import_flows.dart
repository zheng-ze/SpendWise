import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/import_robot.dart';
import '../support/robots/settings_robot.dart';

void importFlows() {
  flowTest('import-invalid', 'leaves data intact', _invalid);
}

Future<void> _invalid(FlowApp app) async {
  final settings = SettingsRobot(app);
  final entries = app.ledger.state.entries.keys.toSet();
  final netWorth = app.ledger.netWorth;
  ImportRobot(app).pickInvalidFile();

  await settings.replaceFromMoneyManager();
  await settings.expectImportFailure();

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.state.entries.keys.toSet(), entries);
    expect(app.ledger.netWorth, netWorth);
  });
}
