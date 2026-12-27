import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/entries/transaction_row.dart';
import 'package:spendwise/ui/stats/category_detail/flat_entry_sliver.dart';

import '../../../support/edit_entry_harness.dart';
import '../../../support/ignore_entry.dart';
import '../../../support/pump_app.dart';
import '../../../support/ui_test_timeout.dart';

const _swipeToDelete = Offset(-500, 0);

void main() {
  testWidgets('tapping an entry row in a flat sliver opens that entry', (
    tester,
  ) async {
    final entry = editableEntry();
    final ledger = editLedger([entry]);
    final row = transactionRow(entry, ledger.state);
    final opened = <String>[];
    void record(BuildContext context, String id) => opened.add(id);
    await pumpApp(
      tester,
      _entryList(ledger, [row], onEntryOpened: record),
      ledger: ledger,
    );

    await tester.tap(find.text(entry.name));
    await tester.pumpAndSettle();

    expect(opened, [entry.id]);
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

Widget _entryList(
  Ledger ledger,
  List<TransactionRow> rows, {
  EntryOpener onEntryOpened = ignoreEntry,
}) {
  Widget buildList(BuildContext context, Widget? child) {
    final state = ledger.state;
    final present = rows.where((row) => state.entries.containsKey(row.id));
    final sliver = FlatEntrySliver(
      rows: present.toList(),
      onDeleteEntry: ledger.commands.deleteEntry,
      onEntryOpened: onEntryOpened,
      state: state,
    );
    return CustomScrollView(slivers: [sliver]);
  }

  return Scaffold(
    body: ListenableBuilder(listenable: ledger, builder: buildList),
  );
}
