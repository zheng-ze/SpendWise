import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/money/money_segment.dart';

import '../../support/edit_entry_harness.dart';
import '../../support/ui_test_timeout.dart';
import '../budgets/budget_host_support.dart';
import 'money_host_support.dart';

const _editTitle = 'Edit entry';
const _entryName = 'Lunch';
const _otherEntryName = 'Dinner';
const _scrollStep = 200.0;

Entry _entry(String name, String amount) => Entry(
  amount: Decimal.parse(amount),
  name: name,
  sourceID: budgetAccount.id,
  categoryID: budgetFood.id,
  date: DateTime.utc(2026, 3, 2),
);

Ledger _ledgerWithCountedEntries() {
  final ledger = buildBudgetLedger();
  ledger.commands
    ..addEntry(_entry(_entryName, '-10'))
    ..addEntry(_entry(_otherEntryName, '-12'));
  return ledger;
}

Future<void> _openCountedEntry(WidgetTester tester, LayoutMode mode) async {
  final container = buildBudgetContainer(
    ledger: _ledgerWithCountedEntries(),
    overrides: [startingSegment(MoneySegment.budgets)],
  );
  container.read(budgetModeFixture.notifier).state = mode;
  await pumpMoneyApp(tester, container);
  addTearDown(() => closeAllSheets(tester));
  await tapBudget(tester, 'b2');

  await tester.scrollUntilVisible(
    find.text(_entryName),
    _scrollStep,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(_entryName));
  await tester.pumpAndSettle();
}

void _expectEditSheetForTappedEntry() {
  final sheet = find.byType(AppSheet);
  expect(sheet, findsOneWidget);
  expect(find.text(_editTitle), findsOneWidget);
  expect(
    find.descendant(of: sheet, matching: find.text(_entryName)),
    findsWidgets,
  );
  expect(
    find.descendant(of: sheet, matching: find.text(_otherEntryName)),
    findsNothing,
  );
}

void main() {
  testWidgets('tapping a counted budget row opens Edit entry for that entry', (
    tester,
  ) async {
    await _openCountedEntry(tester, LayoutMode.phone);

    _expectEditSheetForTappedEntry();
  }, timeout: uiTestTimeout);

  testWidgets('tapping a counted row in the budget pane opens that entry', (
    tester,
  ) async {
    await _openCountedEntry(tester, LayoutMode.open);

    _expectEditSheetForTappedEntry();
  }, timeout: uiTestTimeout);
}
