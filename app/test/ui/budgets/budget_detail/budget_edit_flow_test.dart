import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_limit_edit_sheet.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/sheet_occupancy.dart';

import '../../../support/layout_mode_label.dart';
import '../../../support/pane_fixture.dart';
import '../../../support/ui_test_timeout.dart';
import '../budget_host_support.dart';

const _budgetID = 'b2';
const _otherBudgetID = 'b1';
const _editLabel = 'Edit';
const _changeLimitLabel = 'Change limit';
const _outsideSheetOffset = Offset(5, 5);
const _handOffFrames = 30;
const _frameStep = Duration(milliseconds: 16);

final Finder _actionRows = find.descendant(
  of: find.byType(AppPickerSheet),
  matching: find.byType(ListTile),
);
final Finder _limitEditor = find.byType(BudgetLimitEditSheet);

Future<void> _openActions(WidgetTester tester, LayoutMode mode) async {
  final phone = mode == LayoutMode.phone;
  final trigger = phone ? find.byTooltip(_editLabel) : find.text(_editLabel);
  await tester.tap(trigger);
  await tester.pumpAndSettle();
}

Future<ProviderContainer> _pumpWithActions(
  WidgetTester tester,
  LayoutMode mode, {
  Ledger? ledger,
}) async {
  final container = await pumpBudgetHost(
    tester,
    mode: mode,
    ledger: ledger ?? buildBudgetLedger(),
  );
  await tapBudget(tester, _budgetID);
  await _openActions(tester, mode);
  return container;
}

void _expectLimits(Ledger ledger) {
  expect(ledger.state.budgets[_budgetID]!.limit, Decimal.fromInt(50));
  expect(ledger.state.budgets[_otherBudgetID]!.limit, Decimal.fromInt(100));
}

Future<void> _dismissOutside(WidgetTester tester) async {
  await tester.tapAt(_outsideSheetOffset);
  await tester.pumpAndSettle();
}

void main() {
  for (final mode in [LayoutMode.phone, LayoutMode.open]) {
    testWidgets(
      '${layoutModeLabel(mode)}: dismissing the actions changes nothing',
      (tester) async {
        final ledger = buildBudgetLedger();
        final container = await _pumpWithActions(tester, mode, ledger: ledger);

        await _dismissOutside(tester);

        expect(_actionRows, findsNothing);
        expect(_limitEditor, findsNothing);
        expect(container.read(selectedBudgetProvider), _budgetID);
        _expectLimits(ledger);
      },
      timeout: uiTestTimeout,
    );

    testWidgets(
      '${layoutModeLabel(mode)}: Change limit hands off to the editor with the '
      'shell covered on every frame',
      (tester) async {
        final container = await _pumpWithActions(tester, mode);
        await tester.tap(find.text(_changeLimitLabel));
        for (var frame = 0; frame < _handOffFrames; frame++) {
          await tester.pump(_frameStep);
          expect(container.read(sheetOccupancyProvider).hasSheets, isTrue);
        }
        await tester.pumpAndSettle();

        expect(_limitEditor, findsOneWidget);
        expect(find.text('50.00'), findsWidgets);
        expect(container.read(selectedBudgetProvider), _budgetID);
      },
      timeout: uiTestTimeout,
    );
  }

  testWidgets('Edit after dismissing Change limit reopens the actions', (
    tester,
  ) async {
    await _pumpWithActions(tester, LayoutMode.open);
    await tester.tap(find.text(_changeLimitLabel));
    await tester.pumpAndSettle();
    await _dismissOutside(tester);
    expect(_limitEditor, findsNothing);

    await _openActions(tester, LayoutMode.open);

    expect(_actionRows, findsNWidgets(2));
  }, timeout: uiTestTimeout);

  testWidgets('a replaced selection leaves nothing to choose and writes '
      'nothing', (tester) async {
    final ledger = buildBudgetLedger();
    final container = await _pumpWithActions(
      tester,
      LayoutMode.open,
      ledger: ledger,
    );

    container.read(selectedBudgetProvider.notifier).value = _otherBudgetID;
    await tester.pumpAndSettle();

    expect(_actionRows, findsNothing);
    expect(_limitEditor, findsNothing);
    _expectLimits(ledger);
  }, timeout: uiTestTimeout);

  testWidgets('a replaced ledger leaves nothing to choose and writes '
      'nothing', (tester) async {
    final oldLedger = buildBudgetLedger();
    final container = await _pumpWithActions(
      tester,
      LayoutMode.open,
      ledger: oldLedger,
    );
    final replacement = buildBudgetLedger();

    container.read(ledgerFixture.notifier).state = replacement;
    await tester.pumpAndSettle();

    expect(_actionRows, findsNothing);
    expect(_limitEditor, findsNothing);
    _expectLimits(oldLedger);
    _expectLimits(replacement);
  }, timeout: uiTestTimeout);

  testWidgets('a budget deleted remotely while the actions are open closes '
      'them and opens no editor', (tester) async {
    final ledger = buildBudgetLedger();
    await _pumpWithActions(tester, LayoutMode.open, ledger: ledger);

    ledger.commands.deleteBudget(_budgetID);
    await tester.pumpAndSettle();

    expect(find.text(_changeLimitLabel), findsNothing);
    expect(_limitEditor, findsNothing);
    expect(ledger.state.budgets.containsKey(_budgetID), isFalse);
    expect(ledger.state.budgets[_otherBudgetID]!.limit, Decimal.fromInt(100));
  }, timeout: uiTestTimeout);
}
