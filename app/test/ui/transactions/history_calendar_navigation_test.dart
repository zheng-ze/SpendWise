import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/transactions/calendar/history_calendar_view.dart';
import 'package:spendwise/ui/transactions/transactions_flow.dart';

import '../../support/edit_entry_harness.dart';
import '../../support/pump_app.dart';
import '../../support/row_tap.dart';
import '../../support/ui_test_timeout.dart';

const _calendarSegment = 'Calendar';
const _editTitle = 'Edit entry';

final _today = DateTime.utc(2027, 6, 15);
final _entryDay = DateTime.utc(2027, 6, 10);

void main() {
  // Navigation: Calendar day -> entry row must reach the phone edit sheet.
  testWidgets('tapping a Calendar day entry installs an Edit entry sheet', (
    tester,
  ) async {
    final entry = Entry(
      amount: Decimal.parse('-5'),
      name: 'Coffee run',
      sourceID: editChecking.id,
      categoryID: editGroceries.id,
      date: _entryDay,
    );
    await pumpApp(
      tester,
      const TransactionsFlow(),
      ledger: editLedger([entry]),
      today: _today,
    );
    addTearDown(() => closeAllSheets(tester));

    await tapRow(tester, find.text(_calendarSegment));
    await tapRow(
      tester,
      find.byKey(historyCalendarDayKey(_entryDay)),
      scrollIntoView: true,
    );
    await tapRow(tester, find.text(entry.name), scrollIntoView: true);

    expect(find.byType(AppSheet), findsOneWidget);
    expect(find.text(_editTitle), findsOneWidget);
  }, timeout: uiTestTimeout);
}
