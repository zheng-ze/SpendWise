import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/ui_test_timeout.dart';
import 'budget_detail_test_support.dart';

const _scrollStep = 200.0;

void main() {
  testWidgets('tapping a counted row asks the host to open that entry', (
    tester,
  ) async {
    final lunch = Entry(
      amount: dec('-10'),
      name: 'Lunch',
      sourceID: checkingAccount.id,
      date: DateTime.utc(2026, 10),
    );
    final opened = <String>[];
    await pumpDetailScreen(
      tester,
      ledger: detailLedger(budgets: [detailBudget()], entries: [lunch]),
      onEntryOpened: (_, id) => opened.add(id),
    );

    await tester.scrollUntilVisible(find.text('Lunch'), _scrollStep);
    await tester.pump();
    await tester.tap(find.text('Lunch'));
    await tester.pumpAndSettle();

    expect(opened, [lunch.id]);
  }, timeout: uiTestTimeout);
}
