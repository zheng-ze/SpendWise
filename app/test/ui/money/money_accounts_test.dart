import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/display_preference_bindings.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/accounts/accounts_flow.dart';
import 'package:spendwise/ui/accounts/accounts_screen.dart';
import 'package:spendwise/ui/accounts/accounts_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_flow.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/money/money_flow.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/transactions/transactions_flow.dart';

import '../../support/ledger_overrides.dart';
import '../../support/material_tooltip_finder.dart';
import '../../support/phone_shell.dart';
import '../../support/sheet_routes.dart';
import '../../support/ui_test_timeout.dart';
import '../accounts/accounts_flow_fixture.dart';
import 'money_host_support.dart';

const _routeTransition = Duration(milliseconds: 500);
const _phoneWindow = Size(390, 844);
const _retainedBudgetId = 'b0000000-0000-0000-0000-000000000001';
const _retentionSheetTimeout = Duration(seconds: 5);

Ledger _retentionLedger() {
  final budget = Budget(
    id: _retainedBudgetId,
    categoryID: null,
    limit: Decimal.fromInt(100),
  );
  return Ledger(state: LedgerState(budgets: {budget.id: budget}));
}

void _expectRegisterFor(
  WidgetTester tester, {
  required String title,
  required Set<String> scopeIDs,
}) {
  final flow = tester.widget<TransactionsFlow>(find.byType(TransactionsFlow));
  expect(flow.initialScope!.title, title);
  expect(flow.initialScope!.scopeIDs, scopeIDs);
  expect(find.text(title), findsOneWidget);
}

Future<ProviderContainer> _pumpRegisters(WidgetTester tester) async {
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverrides(buildAccountsLedger()),
      ...analysisBindings(),
      ...displayPreferenceBindings,
    ],
  );
  addTearDown(container.dispose);
  await pumpMoneyApp(tester, container, size: _phoneWindow);
  return container;
}

void main() {
  testWidgets(
    'desktop isolation keeps the Money and Budgets Flows and mounts only the visible segment',
    (tester) => _verifyMoneySegmentLifetime(tester, LayoutMode.desktop),
    timeout: uiTestTimeout,
  );

  testWidgets('AccountOpened pushes a TransactionsFlow with a tappable back '
      'button, so a platform with no system back gesture can still return to '
      'the accounts list', (tester) async {
    final container = await _pumpRegisters(tester);

    container.read(accountsViewModelProvider.notifier).openAccount(checking.id);
    await tester.pumpAndSettle();

    expect(find.byType(AccountsScreen), findsNothing);

    _expectRegisterFor(
      tester,
      title: checking.name,
      scopeIDs: {checking.id, rentPocket.id},
    );

    final backButtonFinder = find.byTooltip('Back');
    expect(backButtonFinder, findsOneWidget);

    await tester.tap(backButtonFinder);
    await tester.pumpAndSettle();

    expect(find.byType(AccountsScreen), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('AccountAloneOpened pushes a register scoped to that account', (
    tester,
  ) async {
    final container = await _pumpRegisters(tester);

    container
        .read(accountsViewModelProvider.notifier)
        .openAccountAlone(checking.id);
    await tester.pumpAndSettle();

    expect(find.byType(AccountsScreen), findsNothing);
    _expectRegisterFor(tester, title: checking.name, scopeIDs: {checking.id});
    expect(find.byTooltip('Back'), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('PocketOpened pushes a register scoped to that pocket', (
    tester,
  ) async {
    final container = await _pumpRegisters(tester);
    container
        .read(accountsViewModelProvider.notifier)
        .toggleExpanded(checking.id);
    await tester.pumpAndSettle();

    container
        .read(accountsViewModelProvider.notifier)
        .openPocket(rentPocket.id);
    await tester.pumpAndSettle();

    expect(find.byType(AccountsScreen), findsNothing);
    _expectRegisterFor(
      tester,
      title: rentPocket.name,
      scopeIDs: {rentPocket.id},
    );
    expect(find.byTooltip('Back'), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('a reopened scoped register starts at the current month', (
    tester,
  ) async {
    final container = await _pumpRegisters(tester);
    final currentMonth = formatMonthLabel(container.read(todayProvider));

    container.read(accountsViewModelProvider.notifier).openAccount(checking.id);
    await tester.pumpAndSettle();
    await tester.tap(findMaterialTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text(currentMonth), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    container.read(accountsViewModelProvider.notifier).openAccount(checking.id);
    await tester.pumpAndSettle();

    expect(find.text(currentMonth), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets(
    'scoped Transactions fills Money content and Back restores Accounts state',
    (tester) async {
      final container = await _pumpRegisters(tester);

      expect(find.text('Money'), findsOneWidget);
      expect(find.text('Budgets'), findsOneWidget);
      expect(find.text('Accounts'), findsOneWidget);
      expect(find.text('Plans'), findsOneWidget);

      container
          .read(accountsViewModelProvider.notifier)
          .toggleExpanded(checking.id);
      container
          .read(accountsViewModelProvider.notifier)
          .openAccount(checking.id);
      await tester.pump();
      await tester.pump(_routeTransition);

      expect(find.text('Money'), findsNothing);
      expect(find.text('Budgets'), findsNothing);
      expect(find.text('Accounts'), findsNothing);
      expect(find.text('Plans'), findsNothing);
      expect(find.text('Main Checking'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      await tester.pump(_routeTransition);

      expect(find.text('Money'), findsOneWidget);
      expect(find.text('Accounts'), findsOneWidget);
      expect(find.byType(AccountsScreen), findsOneWidget);
      expect(container.read(moneySegmentProvider), MoneySegment.accounts);
      expect(
        container.read(accountsViewModelProvider).value?.expandedAccountId,
        checking.id,
      );
    },
    timeout: uiTestTimeout,
  );
}

List<Element> _moneyFlowElements(WidgetTester tester) => [
  tester.element(find.byType(MoneyFlow, skipOffstage: false)),
  tester.element(find.byType(BudgetsFlow, skipOffstage: false)),
];

void _expectSameFlowElements(WidgetTester tester, List<Element> elements) {
  final current = _moneyFlowElements(tester);
  for (var index = 0; index < elements.length; index++) {
    expect(current[index], same(elements[index]));
  }
}

Future<void> _verifyMoneySegmentLifetime(
  WidgetTester tester,
  LayoutMode mode,
) async {
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverrides(_retentionLedger()),
      ...analysisBindings(),
      ...displayPreferenceBindings,
      analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
      layoutModeProvider.overrideWithValue(mode),
    ],
  );
  addTearDown(container.dispose);
  await pumpMoneyApp(tester, container, size: const Size(1200, 800));
  expect(find.byType(BudgetsFlow), findsNothing);
  container.read(moneySegmentProvider.notifier).value = MoneySegment.budgets;
  await tester.pumpAndSettle();
  container.read(selectedBudgetProvider.notifier).value = _retainedBudgetId;
  await tester.pumpAndSettle();
  final elements = _moneyFlowElements(tester);
  final context = tester.element(find.byType(WindowShell));
  final route = pushTestSheet(
    context,
    builder: (_) => const AppSheet(header: Text('Form'), body: Text('Draft')),
  );
  await tester.pumpAndSettle();
  expect(route.dimsBackground, isFalse);
  _expectSameFlowElements(tester, elements);
  route.navigator!.pop();
  await tester.pumpAndSettle();
  await route.completed.timeout(_retentionSheetTimeout);
  _expectSameFlowElements(tester, elements);
  expect(find.byType(AccountsFlow, skipOffstage: false), findsNothing);

  container.read(moneySegmentProvider.notifier).value = MoneySegment.accounts;
  await tester.pumpAndSettle();
  expect(find.byType(BudgetsFlow, skipOffstage: false), findsNothing);
  expect(container.read(selectedBudgetProvider.exists), isFalse);
  expect(find.byType(AccountsFlow), findsOneWidget);
}
