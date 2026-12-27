import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_screen.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/money/money_flow.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/plans/plan_detail/plan_detail_screen.dart';
import 'package:spendwise/ui/plans/plan_list/plan_selection.dart';

import '../../support/pane_fixture.dart';
import '../../support/sheet_routes.dart';
import '../../support/ui_test_timeout.dart';
import '../budgets/budget_host_support.dart';
import '../plans/plans_host_support.dart';
import 'money_host_support.dart';

bool _hasDetailOwners(ProviderContainer container, String budgetID) =>
    container.read(budgetDetailViewModelProvider(budgetID).exists) ||
    container.read(budgetDetailContextProvider(budgetID).exists);

void main() {
  testWidgets(
    'open selection shows one pane and selecting another budget replaces it',
    (tester) async {
      final container = await pumpMoneyBudgets(tester, mode: LayoutMode.open);

      await tapBudget(tester, 'b2');
      expect(container.read(selectedBudgetProvider), 'b2');
      expect(find.byKey(detailPaneKey), findsOneWidget);
      expect(find.byType(BudgetDetailScreen), findsNothing);

      final selected = container.read(selectedBudgetProvider);
      await tapBudget(tester, 'b2');
      expect(container.read(selectedBudgetProvider), selected);

      await tester.tap(find.text(r'S$100.00'));
      await tester.pumpAndSettle();
      expect(container.read(selectedBudgetProvider), 'b1');
      expect(find.byKey(detailPaneKey), findsOneWidget);
      expect(_hasDetailOwners(container, 'b2'), isFalse);
      expect(
        container.read(budgetDetailViewModelProvider('b1').exists),
        isTrue,
      );
    },
    timeout: uiTestTimeout,
  );

  testWidgets('desktop retains a selected budget pane and Back clears it', (
    tester,
  ) async {
    final container = await pumpMoneyBudgets(tester, mode: LayoutMode.desktop);
    await tapBudget(tester, 'b2');
    expect(find.byType(BudgetDetailScreen), findsNothing);
    expect(find.byKey(detailPaneKey), findsOneWidget);
    expect(container.read(selectedBudgetProvider), 'b2');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(container.read(selectedBudgetProvider), isNull);
    expect(find.byKey(detailPaneKey), findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets('Back with a pane clears the selection and releases its owners', (
    tester,
  ) async {
    final container = await pumpMoneyBudgets(tester, mode: LayoutMode.open);
    await tapBudget(tester, 'b2');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(container.read(selectedBudgetProvider), isNull);
    expect(find.byKey(detailPaneKey), findsNothing);
    expect(_hasDetailOwners(container, 'b2'), isFalse);
  }, timeout: uiTestTimeout);

  testWidgets(
    'last sheet completion with another Money segment shown leaves no detail',
    _verifyInactiveDeferredPhonePage,
    timeout: uiTestTimeout,
  );

  testWidgets('mo-desk-plans desktop tapping a plan shows its pane', (
    tester,
  ) async {
    final container = await pumpMoneyPlans(tester, mode: LayoutMode.desktop);

    await tapPlan(tester, plansExpensePlan.id);

    expect(container.read(selectedPlanProvider), plansExpensePlan.id);
    expect(find.byKey(detailPaneKey), findsOneWidget);
    expect(find.byType(PlanDetailScreen), findsNothing);
    _expectExpensePlanNameAndAmount();
  }, timeout: uiTestTimeout);

  testWidgets('mo-desk-plans desktop Back closes the pane', (tester) async {
    final container = await pumpMoneyPlans(tester, mode: LayoutMode.desktop);
    await tapPlan(tester, plansExpensePlan.id);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(container.read(selectedPlanProvider), isNull);
    expect(find.byKey(detailPaneKey), findsNothing);
    final row = find.byKey(ValueKey('plan-${plansExpensePlan.id}'));
    expect(row, findsOneWidget);
  }, timeout: uiTestTimeout);
}

Finder _inPane(Finder finder) =>
    find.descendant(of: find.byKey(detailPaneKey), matching: finder);

void _expectExpensePlanNameAndAmount() {
  expect(_inPane(find.text('Rent')), findsOneWidget);
  expect(_inPane(find.text(r'-S$1,200.00')), findsOneWidget);
}

Future<void> _verifyInactiveDeferredPhonePage(WidgetTester tester) async {
  final container = await pumpMoneyBudgets(tester, mode: LayoutMode.open);
  await tapBudget(tester, 'b2');
  final sheet = pushTestSheet(tester.element(find.byType(MoneyFlow)));
  await tester.pumpAndSettle();
  container.read(layoutModeFixture.notifier).state = LayoutMode.phone;
  container.read(moneySegmentProvider.notifier).value = MoneySegment.accounts;
  await tester.pumpAndSettle();
  await closeTestSheet(tester, sheet);
  expect(find.byType(BudgetDetailScreen), findsNothing);
  expect(container.read(selectedBudgetProvider.exists), isFalse);
}
