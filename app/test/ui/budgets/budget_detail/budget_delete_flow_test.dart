import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_screen.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_pane.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';

import '../../../support/layout_mode_label.dart';
import '../../../support/pane_fixture.dart';
import '../../../support/ui_test_timeout.dart';
import '../budget_host_support.dart';

const _budgetID = 'b2';
const _otherBudgetID = 'b1';
const _editLabel = 'Edit';
const _deleteActionLabel = 'Delete budget';
const _cancelLabel = 'Cancel';
const _confirmLabel = 'Delete';
const _confirmTitle = 'Delete the Food budget?';
const _deletedTitle = 'This budget was deleted';
const _outsideOffset = Offset(5, 5);
const _frames = 20;
const _frameStep = Duration(milliseconds: 16);

final Finder _confirmButton = find.widgetWithText(FilledButton, _confirmLabel);
final Finder _cancelButton = find.widgetWithText(TextButton, _cancelLabel);

Entry _lunch() => Entry(
  amount: Decimal.fromInt(-7),
  name: 'Lunch',
  sourceID: budgetAccount.id,
  categoryID: budgetFood.id,
  date: DateTime.utc(2026, 3),
);

Ledger _ledgerWithEntry(Entry entry) {
  final base = buildBudgetLedger().state;
  return Ledger(
    state: LedgerState(
      moneySources: base.moneySources,
      categories: base.categories,
      budgets: base.budgets,
      entries: {entry.id: entry},
    ),
  );
}

Finder _detail(LayoutMode mode) => mode == LayoutMode.phone
    ? find.byType(BudgetDetailScreen)
    : find.byType(BudgetPaneBody);

Future<void> _openEdit(WidgetTester tester, LayoutMode mode) async {
  final phone = mode == LayoutMode.phone;
  final trigger = phone ? find.byTooltip(_editLabel) : find.text(_editLabel);
  await tester.tap(trigger);
  await tester.pumpAndSettle();
}

Future<ProviderContainer> _pumpConfirmation(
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
  await _openEdit(tester, mode);
  await chooseEditAction(tester, _deleteActionLabel);
  return container;
}

void _expectUntouched(Ledger ledger) {
  expect(ledger.state.budgets.keys, containsAll([_budgetID, _otherBudgetID]));
  expect(ledger.state.budgets[_budgetID]!.limit, Decimal.fromInt(50));
}

Future<void> _expectEditStillWorks(WidgetTester tester, LayoutMode mode) async {
  await _openEdit(tester, mode);
  expect(find.text(_deleteActionLabel), findsOneWidget);
}

void main() {
  for (final mode in [LayoutMode.phone, LayoutMode.open]) {
    testWidgets(
      'mo-budget-delete ${layoutModeLabel(mode)}: Cancel writes nothing and '
      'Edit still works',
      (tester) async {
        final ledger = buildBudgetLedger();
        await _pumpConfirmation(tester, mode, ledger: ledger);

        await tester.tap(_cancelButton);
        await tester.pumpAndSettle();

        expect(find.text(_confirmTitle), findsNothing);
        _expectUntouched(ledger);
        await _expectEditStillWorks(tester, mode);
      },
      timeout: uiTestTimeout,
    );

    testWidgets(
      'mo-budget-delete ${layoutModeLabel(mode)}: Back writes nothing and '
      'Edit still works',
      (tester) async {
        final ledger = buildBudgetLedger();
        await _pumpConfirmation(tester, mode, ledger: ledger);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text(_confirmTitle), findsNothing);
        _expectUntouched(ledger);
        await _expectEditStillWorks(tester, mode);
      },
      timeout: uiTestTimeout,
    );

    testWidgets(
      'mo-budget-delete ${layoutModeLabel(mode)}: outside tap writes nothing '
      'and Edit still works',
      (tester) async {
        final ledger = buildBudgetLedger();
        await _pumpConfirmation(tester, mode, ledger: ledger);

        await tester.tapAt(_outsideOffset);
        await tester.pumpAndSettle();

        expect(find.text(_confirmTitle), findsNothing);
        _expectUntouched(ledger);
        await _expectEditStillWorks(tester, mode);
      },
      timeout: uiTestTimeout,
    );

    testWidgets(
      'mo-budget-delete ${layoutModeLabel(mode)}: Delete removes the budget '
      'once, keeps entries, closes the detail and never shows a deleted page',
      (tester) async {
        final entry = _lunch();
        final ledger = _ledgerWithEntry(entry);
        final container = await _pumpConfirmation(tester, mode, ledger: ledger);
        final revision = ledger.revision;

        await tester.tap(_confirmButton);
        for (var frame = 0; frame < _frames; frame++) {
          await tester.pump(_frameStep);
          expect(find.text(_deletedTitle), findsNothing);
        }
        await tester.pumpAndSettle();

        expect(ledger.revision, revision + 1);
        expect(ledger.state.budgets.keys, [_otherBudgetID]);
        expect(ledger.state.entries.containsKey(entry.id), isTrue);
        expect(container.read(selectedBudgetProvider), isNull);
        expect(_detail(mode), findsNothing);
      },
      timeout: uiTestTimeout,
    );
  }

  testWidgets('a replaced selection while the dialog is up writes nothing', (
    tester,
  ) async {
    final ledger = buildBudgetLedger();
    final container = await _pumpConfirmation(
      tester,
      LayoutMode.open,
      ledger: ledger,
    );
    final revision = ledger.revision;

    container.read(selectedBudgetProvider.notifier).value = _otherBudgetID;
    await tester.pumpAndSettle();
    await tester.tap(_confirmButton);
    await tester.pumpAndSettle();

    expect(ledger.revision, revision);
    _expectUntouched(ledger);
  }, timeout: uiTestTimeout);

  testWidgets('a replaced ledger while the dialog is up writes nothing', (
    tester,
  ) async {
    final oldLedger = buildBudgetLedger();
    final container = await _pumpConfirmation(
      tester,
      LayoutMode.open,
      ledger: oldLedger,
    );
    final replacement = buildBudgetLedger();
    final revision = oldLedger.revision;

    container.read(ledgerFixture.notifier).state = replacement;
    await tester.pumpAndSettle();
    await tester.tap(_confirmButton);
    await tester.pumpAndSettle();

    expect(oldLedger.revision, revision);
    _expectUntouched(oldLedger);
    _expectUntouched(replacement);
  }, timeout: uiTestTimeout);

  testWidgets('a budget deleted remotely while the dialog is up leaves '
      'the ledger as the remote delete left it', (tester) async {
    final ledger = buildBudgetLedger();
    final container = await _pumpConfirmation(
      tester,
      LayoutMode.open,
      ledger: ledger,
    );

    ledger.commands.deleteBudget(_budgetID);
    await tester.pumpAndSettle();
    final revision = ledger.revision;
    await tester.tap(_confirmButton);
    await tester.pumpAndSettle();

    expect(ledger.revision, revision);
    expect(ledger.state.budgets.keys, [_otherBudgetID]);
    expect(_confirmButton, findsNothing);
    expect(container.read(selectedBudgetProvider), isNull);
  }, timeout: uiTestTimeout);

  for (final mode in [LayoutMode.phone, LayoutMode.open]) {
    testWidgets(
      '${layoutModeLabel(mode)}: a budget removed through the ledger closes the '
      'detail and clears the selection',
      (tester) async {
        final ledger = buildBudgetLedger();
        final container = await pumpBudgetHost(
          tester,
          mode: mode,
          ledger: ledger,
        );
        await tapBudget(tester, _budgetID);
        expect(_detail(mode), findsOneWidget);

        ledger.commands.deleteBudget(_budgetID);
        await tester.pumpAndSettle();

        expect(container.read(selectedBudgetProvider), isNull);
        expect(_detail(mode), findsNothing);
        expect(find.text(_deletedTitle), findsNothing);
      },
      timeout: uiTestTimeout,
    );
  }
}
