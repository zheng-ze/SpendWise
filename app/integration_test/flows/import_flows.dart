import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/accounts_robot.dart';
import '../support/robots/import_robot.dart';
import '../support/robots/settings_robot.dart';
import '../support/robots/transactions_robot.dart';

const _importedName = 'Flow imported lunch';

void importFlows() {
  flowTest('import', 'replaces contents', _import);
  flowTest('import-invalid', 'leaves data intact', _invalid);
}

Future<void> _import(FlowApp app) async {
  final accounts = AccountsRobot(app);
  final transactions = TransactionsRobot(app);
  ImportRobot(app).pickWorkbook(note: _importedName);

  final settings = SettingsRobot(app);
  await settings.replaceFromMoneyManager();
  await settings.acknowledgeImport();

  await app.verifyAcrossRelaunch(() async {
    final state = app.ledger.state;
    expect(state.entries.values.map((entry) => entry.name), [_importedName]);
    expect(state.plans, isEmpty);
    await transactions.expectInSearch(_importedName);
    final cash = app.ledger.accountNamed('Cash');
    await accounts.openAndExpectBalance(cash, app.ledger.totalOf(cash));
  });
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
