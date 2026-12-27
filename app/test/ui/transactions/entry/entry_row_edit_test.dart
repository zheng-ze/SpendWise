import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';

import '../../../support/edit_entry_harness.dart';
import '../../../support/ui_test_timeout.dart';
import '../../budgets/budget_detail/budget_detail_test_support.dart';

const _editTitle = 'Edit entry';
const _scrollStep = 200.0;

void main() {
  testWidgets('tapping a counted budget row installs Edit entry', (
    tester,
  ) async {
    final lunch = Entry(
      amount: dec('-10'),
      name: 'Lunch',
      sourceID: checkingAccount.id,
      date: DateTime.utc(2026, 10),
    );
    await pumpDetailScreen(
      tester,
      ledger: detailLedger(budgets: [detailBudget()], entries: [lunch]),
    );
    addTearDown(() => closeAllSheets(tester));

    await tester.scrollUntilVisible(find.text('Lunch'), _scrollStep);
    await tester.pump();
    await tester.tap(find.text('Lunch'));
    await tester.pumpAndSettle();

    expect(find.byType(AppSheet), findsOneWidget);
    expect(find.text(_editTitle), findsOneWidget);
  }, timeout: uiTestTimeout);
}
