import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/transactions/history_biggest_entries_tile.dart';
import 'package:spendwise/ui/transactions/transactions_flow.dart';
import 'package:spendwise/ui/transactions/transactions_scope.dart';
import 'package:spendwise/ui/transactions/trends_detail_action.dart';

import '../../support/edit_entry_harness.dart';
import '../../support/pump_app.dart';
import '../../support/row_tap.dart';
import '../../support/ui_test_timeout.dart';
import 'stub_trends_route.dart';

const _scopeTitle = 'Checking';
const _editTitle = 'Edit entry';
const _trendsStub = 'Trends stub';

Future<void> _pumpScopedFlow(WidgetTester tester, Entry entry) async {
  final scope = TransactionsScope(
    title: _scopeTitle,
    scopeIDs: {editChecking.id},
  );
  await pumpApp(
    tester,
    TransactionsFlow(initialScope: scope, trendsRouteBuilder: stubTrendsRoute),
    ledger: editLedger([entry]),
    today: DateTime.utc(2026, 1, 15),
  );
  addTearDown(() => closeAllSheets(tester));
}

void main() {
  testWidgets('tapping a register row installs an Edit entry sheet', (
    tester,
  ) async {
    final entry = editableEntry();
    await _pumpScopedFlow(tester, entry);

    await tapRow(tester, find.text(entry.name));

    expect(find.byType(AppSheet), findsOneWidget);
    expect(find.text(_editTitle), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('tapping a Biggest entries row installs an Edit entry sheet', (
    tester,
  ) async {
    final entry = editableEntry();
    await pumpApp(
      tester,
      const TransactionsFlow(trendsRouteBuilder: stubTrendsRoute),
      ledger: editLedger([entry]),
      today: DateTime.utc(2026, 1, 15),
    );
    addTearDown(() => closeAllSheets(tester));

    final tileRow = find.descendant(
      of: find.byType(HistoryBiggestEntriesTile),
      matching: find.text(entry.name),
    );
    await tapRow(tester, tileRow, scrollIntoView: true);

    expect(find.byType(AppSheet), findsOneWidget);
    expect(find.text(_editTitle), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('asking for Trends pushes the route the host builds', (
    tester,
  ) async {
    var builds = 0;
    TransitionRoute<void> record(VoidCallback onEnded) {
      builds += 1;
      return MaterialPageRoute<void>(builder: (_) => const Text(_trendsStub));
    }

    await pumpApp(
      tester,
      TransactionsFlow(trendsRouteBuilder: record),
      ledger: editLedger([editableEntry()]),
      today: DateTime.utc(2026, 1, 15),
    );

    await tapRow(
      tester,
      find.text(trendsDetailActionLabel),
      scrollIntoView: true,
    );

    expect(builds, 1);
    expect(find.text(_trendsStub), findsOneWidget);
  }, timeout: uiTestTimeout);
}
