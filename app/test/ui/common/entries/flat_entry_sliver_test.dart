import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/entries/flat_entry_sliver.dart';
import 'package:spendwise/ui/common/entries/transaction_row.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';

import '../../../support/edit_entry_harness.dart';
import '../../../support/pump_app.dart';
import '../../../support/ui_test_timeout.dart';

const _editTitle = 'Edit entry';
const _swipeToDelete = Offset(-500, 0);

void main() {
  testWidgets('tapping an entry row in a flat sliver installs Edit entry', (
    tester,
  ) async {
    final entry = editableEntry();
    final ledger = editLedger([entry]);
    final row = transactionRow(entry, ledger.state);
    await pumpApp(tester, _entryList(ledger, [row]), ledger: ledger);
    addTearDown(() => closeAllSheets(tester));

    await tester.tap(find.text(entry.name));
    await tester.pumpAndSettle();

    expect(find.byType(AppSheet), findsOneWidget);
    expect(find.text(_editTitle), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('swiping an entry row and confirming deletes that entry', (
    tester,
  ) async {
    final entry = editableEntry();
    final ledger = editLedger([entry]);
    final row = transactionRow(entry, ledger.state);
    await pumpApp(tester, _entryList(ledger, [row]), ledger: ledger);

    await tester.drag(find.text(row.title), _swipeToDelete);
    await tester.pumpAndSettle();
    expect(find.text('Delete ${row.title}?'), findsOneWidget);
    expect(ledger.state.entries, contains(entry.id));

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text(row.title), findsNothing);
    expect(ledger.state.entries, isNot(contains(entry.id)));
  }, timeout: uiTestTimeout);
}

Widget _entryList(Ledger ledger, List<TransactionRow> rows) {
  Widget buildList(BuildContext context, Widget? child) {
    final state = ledger.state;
    final present = rows.where((row) => state.entries.containsKey(row.id));
    final sliver = FlatEntrySliver(
      rows: present.toList(),
      onDeleteEntry: ledger.commands.deleteEntry,
      state: state,
    );
    return CustomScrollView(slivers: [sliver]);
  }

  return Scaffold(
    body: ListenableBuilder(listenable: ledger, builder: buildList),
  );
}
