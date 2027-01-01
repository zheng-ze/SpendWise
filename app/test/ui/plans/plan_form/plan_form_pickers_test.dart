import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_commands.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/plans/plan_form/plan_form.dart';

import '../../../support/row_tap.dart';
import '../../../support/ui_test_timeout.dart';
import '../plans_host_support.dart';

const _sheetTitle = 'Edit plan';
const _saveLabel = 'Save plan';
const _saveErrorPrefix = 'Could not save plan';
const _planID = 'b0000000-0000-0000-0000-0000000000f1';
const _groceriesName = 'Groceries';
const _diningName = 'Dining';
const _neverLabel = 'Never';
const _chooseDateLabel = 'Choose date';
const _weeklyLabel = 'Every week';
const _endDay = '20';

final TransactionCategory _groceries = _expenseCategory(
  'c0000000-0000-0000-0000-0000000000f1',
  _groceriesName,
);
final TransactionCategory _dining = _expenseCategory(
  'c0000000-0000-0000-0000-0000000000f2',
  _diningName,
);
final _anchor = DateTime.utc(2026, 3, 5);
final Finder _editButton = find.widgetWithText(FilledButton, _sheetTitle);
final Finder _form = find.byType(PlanForm);

TransactionCategory _expenseCategory(String id, String name) =>
    TransactionCategory(
      id: id,
      name: name,
      kind: CategoryKind.expense,
      colorHex: '#00AA00',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'restaurant',
    );

RecurringPlan _plan({DateTime? endDate}) => RecurringPlan(
  id: _planID,
  template: EntryTemplate(
    amount: Decimal.parse('-1200'),
    name: 'Rent',
    sourceID: plansChecking.id,
    categoryID: _groceries.id,
  ),
  frequency: RecurrenceFrequency.monthly,
  anchor: _anchor,
  endDate: endDate,
  lastResolvedDate: subtractDays(_anchor, 1),
);

LedgerState _state(RecurringPlan plan) => LedgerState(
  moneySources: {plansChecking.id: MoneySource.account(plansChecking)},
  categories: {_groceries.id: _groceries, _dining.id: _dining},
  plans: {plan.id: plan},
);

class _SaveFailingCommands extends LedgerCommands {
  const new(super._commit, super._commitWhenUnlocked);

  @override
  List<LedgerChange> updatePlanAndResolve(RecurringPlan plan, DateTime now) =>
      throw UnknownPlan(plan.id);
}

class _SaveFailingLedger extends Ledger {
  new({super.state});

  @override
  LedgerCommands createCommands(
    LedgerCommit commit,
    LedgerCommit commitWhenUnlocked,
  ) => _SaveFailingCommands(commit, commitWhenUnlocked);
}

Future<void> _pumpEdit(WidgetTester tester, Ledger ledger) async {
  await pumpPlansHost(
    tester,
    mode: LayoutMode.phone,
    ledger: ledger,
    brightness: Brightness.light,
  );
  await tapPlan(tester, _planID);
  await tester.tap(_editButton);
  await tester.pumpAndSettle();
}

Future<void> _tapFormRow(WidgetTester tester, String label) =>
    tapRow(tester, find.widgetWithText(ListTile, label), scrollIntoView: true);

Future<void> _tapText(WidgetTester tester, String text) =>
    tapRow(tester, find.text(text));

Future<void> _tapKey(WidgetTester tester, Key key) =>
    tapRow(tester, find.byKey(key));

Future<void> _save(WidgetTester tester) => _tapText(tester, _saveLabel);

Ledger _ledgerWith(RecurringPlan plan) => Ledger(state: _state(plan));

RecurringPlan _saved(Ledger ledger) => ledger.state.plans[_planID]!;

void main() {
  testWidgets('choosing a frequency saves it to the plan', (tester) async {
    final ledger = _ledgerWith(_plan());
    await _pumpEdit(tester, ledger);

    await _tapFormRow(tester, 'Repeat');
    await _tapText(tester, _weeklyLabel);
    await _save(tester);

    expect(_saved(ledger).frequency, RecurrenceFrequency.weekly);
    expect(_form, findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets('choosing a first date saves it as the plan anchor', (
    tester,
  ) async {
    final ledger = _ledgerWith(_plan());
    await _pumpEdit(tester, ledger);

    await _tapFormRow(tester, 'First date');
    await _tapKey(tester, pickerTodayKey);
    await _tapKey(tester, pickerDoneKey);
    await _save(tester);

    expect(_saved(ledger).anchor, plansToday);
  }, timeout: uiTestTimeout);

  testWidgets('choosing an end date saves it to the plan', (tester) async {
    final ledger = _ledgerWith(_plan());
    await _pumpEdit(tester, ledger);

    await _tapFormRow(tester, 'Ends');
    await _tapText(tester, _chooseDateLabel);
    await _tapFormRow(tester, 'End date');
    await _tapText(tester, _endDay);
    await _tapKey(tester, pickerDoneKey);
    await _save(tester);

    expect(_saved(ledger).endDate, DateTime.utc(2026, 3, 20));
  }, timeout: uiTestTimeout);

  testWidgets('choosing Never removes the end date from the plan', (
    tester,
  ) async {
    final ledger = _ledgerWith(_plan(endDate: DateTime.utc(2026, 6)));
    await _pumpEdit(tester, ledger);

    await _tapFormRow(tester, 'Ends');
    await _tapText(tester, _neverLabel);
    expect(find.widgetWithText(ListTile, 'End date'), findsNothing);
    await _save(tester);

    expect(_saved(ledger).endDate, isNull);
  }, timeout: uiTestTimeout);

  testWidgets('choosing a category saves it to the plan', (tester) async {
    final ledger = _ledgerWith(_plan());
    await _pumpEdit(tester, ledger);

    await _tapFormRow(tester, 'Category');
    await _tapText(tester, _diningName);
    await _save(tester);

    expect(_saved(ledger).template.categoryID, _dining.id);
  }, timeout: uiTestTimeout);

  testWidgets('a failed save shows the reason and keeps the sheet open', (
    tester,
  ) async {
    final ledger = _SaveFailingLedger(state: _state(_plan()));
    await _pumpEdit(tester, ledger);
    final revision = ledger.revision;

    await _save(tester);

    expect(find.textContaining(_saveErrorPrefix), findsOneWidget);
    expect(find.byType(AppPickerSheet), findsNothing);
    expect(_form, findsOneWidget);
    expect(ledger.revision, revision);
  }, timeout: uiTestTimeout);
}
