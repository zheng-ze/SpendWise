import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_limit_edit_sheet.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_pane.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_list_view.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/common/sheets/sheet_occupancy.dart';
import 'package:spendwise/ui/money/money_flow.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';
import 'package:spendwise/ui/transactions/entry/entry_form.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';

import '../../support/pane_fixture.dart';
import '../../support/pump_app.dart';
import '../../support/select_destination.dart';
import '../../support/sheet_routes.dart';
import '../../support/shell_sheet_harness.dart';
import '../../support/ui_test_timeout.dart';
import '../budgets/budget_host_support.dart';
import '../money/money_host_support.dart';

const _editLabel = 'Edit';
const _changeLimitLabel = 'Change limit';
const _outsideSheetOffset = Offset(5, 5);

final Finder _limitEditor = find.byType(BudgetLimitEditSheet);

Future<ProviderContainer> _pumpBudgetShell(
  WidgetTester tester, {
  required LayoutMode mode,
  Ledger? ledger,
}) async {
  useWindow(tester, budgetWindow);
  final container = buildBudgetContainer(
    ledger: ledger ?? buildBudgetLedger(),
    overrides: [startingSegment(MoneySegment.budgets)],
  );
  container.read(layoutModeFixture.notifier).state = mode;
  selectDestination(container, ShellDestination.money);
  await pumpShellApp(
    tester,
    container,
    bodies: {ShellDestination.money: (_) => const MoneyFlow()},
  );
  return container;
}

Future<void> _openLimitEditorFromPane(WidgetTester tester) async {
  await tapBudget(tester, 'b2');
  await tester.tap(find.text(_editLabel));
  await chooseEditAction(tester, _changeLimitLabel);
}

void main() {
  testWidgets(
    'desktop shell Add retains the pane and draft through a picker',
    (tester) => _verifyShellAdd(tester, LayoutMode.desktop),
    timeout: uiTestTimeout,
  );

  testWidgets('mo-budget-edit-default covers the shell and an outside tap '
      'dismisses it without a write', (tester) async {
    final ledger = buildBudgetLedger();
    final container = await _pumpBudgetShell(
      tester,
      mode: LayoutMode.open,
      ledger: ledger,
    );
    await _openLimitEditorFromPane(tester);
    expect(container.read(sheetOccupancyProvider).hasSheets, isTrue);
    expect(container.read(selectedBudgetProvider), 'b2');

    await tester.tapAt(_outsideSheetOffset);
    await tester.pumpAndSettle();

    expect(_limitEditor, findsNothing);
    expect(ledger.state.budgets['b2']!.limit, Decimal.fromInt(50));
    expect(container.read(selectedBudgetProvider), 'b2');
    expect(find.byKey(detailPaneKey), findsOneWidget);
  }, timeout: uiTestTimeout);
}

AppSheetRoute<dynamic> _topSheet(WidgetTester tester) {
  final context = tester.element(find.byType(AppSheet).last);
  final route = ModalRoute.of(context);
  if (route is AppSheetRoute<dynamic>) return route;
  throw StateError('Expected an AppSheet route');
}

Future<void> _verifyShellAdd(WidgetTester tester, LayoutMode mode) async {
  final container = await _pumpBudgetShell(tester, mode: mode);
  await tapBudget(tester, 'b2');
  final label = mode == LayoutMode.desktop ? 'Add entry' : 'Add';
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
  final formFinder = find.byType(EntryForm);
  final formState = tester.state(formFinder);
  final addRoute = _topSheet(tester);
  expect(addRoute.dimsBackground, isFalse);
  expect(find.byType(BudgetPaneBody), findsOneWidget);
  expect(find.byKey(detailPaneKey), findsOneWidget);
  expect(find.byType(BudgetsRoot), findsNothing);
  container.read(entryFormViewModelProvider(null).notifier)
    ..setName('kept draft')
    ..requestPickCategory();
  await tester.pumpAndSettle();
  final picker = _topSheet(tester);
  expect(picker, isNot(same(addRoute)));
  expect(picker.dimsBackground, isFalse);
  await closeTestSheet(tester, picker);
  expect(tester.state(formFinder), same(formState));
  expect(
    container
        .read(entryFormViewModelProvider(null))
        .requireValue
        .draft
        .nameText,
    'kept draft',
  );
  await closeTestSheet(tester, addRoute);
  expect(find.byType(BudgetsRoot), findsOneWidget);
  expect(find.byKey(detailPaneKey), findsOneWidget);
  expect(container.read(selectedBudgetProvider), 'b2');
}
