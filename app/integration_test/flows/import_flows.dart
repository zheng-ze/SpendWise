import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../test/support/xlsx_fixture.dart';
import '../support/flow_app.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/app_robot.dart';
import '../support/settle.dart';

const _importRow = 'Import from Money Manager';
const _importedName = 'Flow imported lunch';
const _serialToday = NumericCell('46096.5');

void importFlows() {
  flowTest('import', 'replaces contents', _import);
  flowTest('import-invalid', 'leaves data intact', _invalid);
}

Future<void> _startImport(AppRobot robot) async {
  await robot.open('Settings');
  await robot.tapText(_importRow);
}

Future<void> _import(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  app.importBytes = buildMoneyManagerXlsx(
    rows: [moneyManagerRow(date: _serialToday, note: _importedName)],
  );

  await _startImport(robot);
  await robot.tapButton('Replace');

  await app.verifyAcrossRelaunch(() async {
    final state = app.ledger.state;
    expect(state.entries.values.map((entry) => entry.name), [_importedName]);
    expect(state.plans, isEmpty);
    await robot.searchHistory(_importedName);
    await tester.waitFor(robot.shownText(_importedName));
    await robot.openAccounts();
    final cash = app.ledger.accountNamed('Cash');
    await robot.expectAccountBalance(cash, app.ledger.totalOf(cash));
  });
}

Future<void> _invalid(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  final entries = app.ledger.state.entries.keys.toSet();
  final netWorth = app.ledger.netWorth;
  app.importBytes = utf8.encode('not a workbook');

  await _startImport(robot);
  await robot.tapButton('Replace');
  await tester.waitFor(robot.shownText("Couldn't import"));

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.state.entries.keys.toSet(), entries);
    expect(app.ledger.netWorth, netWorth);
  });
}
