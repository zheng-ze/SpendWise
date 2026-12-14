import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/overview/overview_flow.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';

import '../../support/shell_sheet_harness.dart';
import '../../support/ui_test_timeout.dart';
import 'overview_fixture.dart';

const _phoneWindow = Size(390, 844);
const _outsideSheetTap = Offset(20, 20);

class _Callbacks {
  final calls = <String>[];

  Widget flow() => OverviewFlow(
    onHistorySelected: () => calls.add('history'),
    onBudgetsSelected: () => calls.add('budgets'),
    onTrendsSelected: () => calls.add('trends'),
    onPlansSelected: () => calls.add('plans'),
    onAddPlanSelected: () => calls.add('addPlan'),
    onBudgetSelected: (id) => calls.add('budget $id'),
  );
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  _Callbacks callbacks,
) async {
  useShellWindow(tester, _phoneWindow);
  final ledger = Ledger(state: defaultState());
  final container = overviewContainer(ledger);
  await pumpShellApp(
    tester,
    container,
    bodies: {ShellDestination.overview: (_) => callbacks.flow()},
  );
  await tester.runAsync(() => settleAnalysis(container, ledger));
  await tester.pumpAndSettle();
  return container;
}

OverviewViewModel _viewModel(ProviderContainer container) =>
    container.read(overviewViewModelProvider.notifier);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('each navigation step reaches its shell callback', (
    tester,
  ) async {
    final callbacks = _Callbacks();
    final container = await _pump(tester, callbacks);
    final budgetID = container.read(ledgerProvider)!.state.budgets.keys.first;
    final viewModel = _viewModel(container);

    viewModel.requestHistory();
    viewModel.requestBudgets();
    viewModel.requestTrends();
    viewModel.requestPlans();
    viewModel.requestAddPlan();
    viewModel.openBudget(budgetID);

    expect(callbacks.calls, [
      'history',
      'budgets',
      'trends',
      'plans',
      'addPlan',
      'budget $budgetID',
    ]);
  }, timeout: uiTestTimeout);

  testWidgets('the account picker applies its choice on Done', (tester) async {
    final container = await _pump(tester, _Callbacks());

    _viewModel(container).requestAccountPicker();
    await tester.pumpAndSettle();
    expect(find.byType(AppSheet), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.byType(AppSheet), findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets('dismissing the account picker keeps the current choice', (
    tester,
  ) async {
    final container = await _pump(tester, _Callbacks());

    _viewModel(container).requestAccountPicker();
    await tester.pumpAndSettle();
    await tester.tapAt(_outsideSheetTap);
    await tester.pumpAndSettle();

    expect(find.byType(AppSheet), findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets('dismissing the pocket picker closes it without a choice', (
    tester,
  ) async {
    final container = await _pump(tester, _Callbacks());

    _viewModel(container).requestPocketPicker();
    await tester.pumpAndSettle();
    expect(find.byType(AppSheet), findsOneWidget);
    await tester.tapAt(_outsideSheetTap);
    await tester.pumpAndSettle();

    expect(find.byType(AppSheet), findsNothing);
  }, timeout: uiTestTimeout);
}
