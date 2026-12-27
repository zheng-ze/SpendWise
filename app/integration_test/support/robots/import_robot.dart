import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/import/money_manager/money_manager_importer.dart';

import '../../../test/support/xlsx_fixture.dart';
import '../flow_app.dart';

const _serialToday = NumericCell('46096.5');

class ImportRobot {
  new(this._app);

  final FlowApp _app;

  void pickWorkbook({required String note}) {
    final row = moneyManagerRow(date: _serialToday, note: note);
    final bytes = buildMoneyManagerXlsx(rows: [row]);
    expect(readAndBuildMoneyManagerLedger(bytes), isA<ImportBuilt>());
    _app.importBytes = bytes;
  }

  void pickInvalidFile() {
    final bytes = utf8.encode('not a workbook');
    expect(readAndBuildMoneyManagerLedger(bytes), isA<ImportBuildRejected>());
    _app.importBytes = bytes;
  }
}
