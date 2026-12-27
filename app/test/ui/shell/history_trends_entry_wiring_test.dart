import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_screen.dart';
import 'package:spendwise/ui/stats/trends_flow.dart';
import 'package:spendwise/ui/transactions/trends_detail_action.dart';

import '../../support/edit_entry_harness.dart';
import '../../support/pump_app.dart';
import '../../support/select_destination.dart';
import '../../support/ui_test_timeout.dart';
import '../overview/overview_fixture.dart';
import 'boot_chrome_host.dart';

const _entryName = 'Shop run';
const _otherEntryName = 'Snack';
const _categoryName = 'Groceries';

Future<void> _openTrendsFromHistory(WidgetTester tester) async {
  final ledger = Ledger(state: defaultState());
  final container = overviewContainer(
    ledger,
    overrides: [appPhaseProvider.overrideWithValue(const Ready())],
  );
  selectDestination(container, ShellDestination.history);
  useWindow(tester, phoneWindow);
  await pumpBootChrome(tester, container);
  await tester.runAsync(() => settleAnalysis(container, ledger));
  await tester.pumpAndSettle();

  await tester.tap(find.text(trendsDetailActionLabel));
  await tester.pumpAndSettle();
  await tester.runAsync(() => settleAnalysis(container, ledger));
  await tester.pumpAndSettle();
}

Future<void> _revealAndTap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('See more detail in History opens Trends', (tester) async {
    await _openTrendsFromHistory(tester);

    expect(find.byType(TrendsFlow), findsOneWidget);
    expect(find.byType(CategoryDetailScreen), findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets('tapping an entry reached through Trends opens that entry', (
    tester,
  ) async {
    await _openTrendsFromHistory(tester);
    addTearDown(() => closeAllSheets(tester));
    await _revealAndTap(tester, find.text(_categoryName).last);
    await _revealAndTap(tester, find.text(_entryName));

    expectEditSheetFor(_entryName, not: _otherEntryName);
  }, timeout: uiTestTimeout);
}
