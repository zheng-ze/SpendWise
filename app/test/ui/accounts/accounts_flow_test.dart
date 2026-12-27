import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/accounts/account_form/account_form.dart';
import 'package:spendwise/ui/accounts/account_form/account_form_logic.dart';
import 'package:spendwise/ui/accounts/account_form/account_form_view_model.dart';
import 'package:spendwise/ui/accounts/accounts_flow.dart';
import 'package:spendwise/ui/accounts/accounts_screen.dart';
import 'package:spendwise/ui/accounts/accounts_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_flow.dart';
import 'package:spendwise/ui/common/inputs/segmented_control.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/pickers/two_column_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/money/money_flow.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/shell/app_shell.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';

import '../../support/ledger_overrides.dart';
import '../../support/material_tooltip_finder.dart';
import '../../support/phone_shell.dart';
import '../../support/select_destination.dart';
import '../../support/shell_sheet_harness.dart';
import '../../support/ui_test_timeout.dart';

Future<void> _pumpAccountsShell(
  WidgetTester tester,
  ProviderContainer container, {
  String? Function()? moneySourceId,
}) => pumpShellApp(
  tester,
  container,
  moneySourceId: moneySourceId,
  bodies: {ShellDestination.money: (_) => const MoneyFlow()},
);

const _midTransition = Duration(milliseconds: 50);
const _routeTransition = Duration(milliseconds: 500);

void main() {
  testWidgets(
    'desktop isolation keeps the Money and Budgets Flows and mounts only the visible segment',
    (tester) => _verifyMoneySegmentLifetime(tester, LayoutMode.desktop),
    timeout: uiTestTimeout,
  );

  final checking = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Main Checking',
    type: AccountType.checking,
    subPocketIDs: const {'a0000000-0000-0000-0000-000000000003'},
  );
  final card = Account(
    id: 'a0000000-0000-0000-0000-000000000002',
    name: 'Travel Card',
    type: AccountType.card,
  );
  final rentPocket = SubPocket(
    id: 'a0000000-0000-0000-0000-000000000003',
    name: 'Rent',
  );

  Ledger buildLedger() {
    return Ledger(
      state: LedgerState(
        moneySources: {
          checking.id: MoneySource.account(checking),
          card.id: MoneySource.account(card),
          rentPocket.id: MoneySource.pocket(rentPocket),
        },
      ),
    );
  }

  Future<ProviderContainer> pumpFlow(WidgetTester tester, Ledger ledger) async {
    final container = ProviderContainer(
      overrides: [...ledgerOverrides(ledger), ...analysisBindings()],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: phoneShell(const AccountsFlow(header: SizedBox.shrink())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('AccountOpened pushes a TransactionsFlow with a tappable back '
      'button, so a platform with no system back gesture can still return to '
      'the accounts list', (tester) async {
    final container = await pumpFlow(tester, buildLedger());

    container.read(accountsViewModelProvider.notifier).openAccount(checking.id);
    await tester.pumpAndSettle();

    expect(find.byType(AccountsScreen), findsNothing);

    final backButtonFinder = find.byTooltip('Back');
    expect(backButtonFinder, findsOneWidget);

    await tester.tap(backButtonFinder);
    await tester.pumpAndSettle();

    expect(find.byType(AccountsScreen), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('AccountAloneOpened pushes a register scoped to that account', (
    tester,
  ) async {
    final container = await pumpFlow(tester, buildLedger());

    container
        .read(accountsViewModelProvider.notifier)
        .openAccountAlone(checking.id);
    await tester.pumpAndSettle();

    expect(find.byType(AccountsScreen), findsNothing);
    expect(find.byTooltip('Back'), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('PocketOpened pushes a register scoped to that pocket', (
    tester,
  ) async {
    final container = await pumpFlow(tester, buildLedger());
    container
        .read(accountsViewModelProvider.notifier)
        .toggleExpanded(checking.id);
    await tester.pumpAndSettle();

    container
        .read(accountsViewModelProvider.notifier)
        .openPocket(rentPocket.id);
    await tester.pumpAndSettle();

    expect(find.byType(AccountsScreen), findsNothing);
    expect(find.byTooltip('Back'), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('SourceEditRequested opens the edit sheet for that holder', (
    tester,
  ) async {
    final container = await pumpFlow(tester, buildLedger());

    container
        .read(accountsViewModelProvider.notifier)
        .requestSourceEdit(checking.id);
    await tester.pumpAndSettle();

    expect(find.text('Edit Account'), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('a closed account form sheet discards its draft', (tester) async {
    final container = await pumpFlow(tester, buildLedger());
    final accounts = container.read(accountsViewModelProvider.notifier)
      ..requestNewAccount();
    await tester.pumpAndSettle();
    container
        .read(accountFormViewModelProvider.notifier)
        .setKind(AccountFormKind.subpocket);
    await tester.pumpAndSettle();
    expect(find.text('New Subpocket'), findsOneWidget);

    Navigator.of(tester.element(find.byType(AccountForm))).pop();
    await tester.pumpAndSettle();
    accounts.requestNewAccount();
    await tester.pumpAndSettle();

    expect(find.text('New Subpocket'), findsNothing);
    expect(find.text('New Account'), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('a reopened scoped register starts at the current month', (
    tester,
  ) async {
    final container = await pumpFlow(tester, buildLedger());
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
    'ignores parent selection after the originating form route is removed',
    (tester) async {
      final container = await pumpFlow(tester, buildLedger());

      container.read(accountsViewModelProvider.notifier).requestNewAccount();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Subpocket'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Discarded draft');
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();

      final formContext = tester.element(find.byType(AccountForm));
      Navigator.of(formContext, rootNavigator: true)
        ..pop(const PickerChose('a0000000-0000-0000-0000-000000000001'))
        ..pop();
      await tester.pump(_midTransition);
      expect(find.byType(AccountForm), findsOneWidget);
      expect(
        container.read(accountFormViewModelProvider).value?.parentId,
        isNull,
      );
      await tester.pumpAndSettle();

      container.read(accountsViewModelProvider.notifier).requestNewAccount();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Subpocket'));
      await tester.pumpAndSettle();

      expect(find.text('Select'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        isEmpty,
      );
    },
    timeout: uiTestTimeout,
  );

  testWidgets(
    'scoped Transactions fills Money content and Back restores Accounts state',
    (tester) async {
      final ledger = buildLedger();
      final container = ProviderContainer(
        overrides: [...ledgerOverrides(ledger), ...analysisBindings()],
      );
      addTearDown(container.dispose);

      selectDestination(container, ShellDestination.money);
      await _pumpAccountsShell(tester, container);

      expect(find.text('Money'), findsNWidgets(2));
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

      expect(find.text('Money'), findsOneWidget);
      expect(find.text('Budgets'), findsNothing);
      expect(find.text('Accounts'), findsNothing);
      expect(find.text('Plans'), findsNothing);
      expect(find.text('Main Checking'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      await tester.pump(_routeTransition);

      expect(find.text('Money'), findsNWidgets(2));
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

  testWidgets(
    'scoped Transactions route survives Add presentation changes and Back',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late ProviderContainer container;
      container = ProviderContainer(
        overrides: [
          ...ledgerOverrides(buildLedger()),
          ...analysisBindings(),
          layoutModeProvider.overrideWithValue(LayoutMode.open),
        ],
      );
      addTearDown(container.dispose);
      selectDestination(container, ShellDestination.money);

      await _pumpAccountsShell(
        tester,
        container,
        moneySourceId: container.read(activeMoneySourceProvider),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Main Checking'));
      await tester.pumpAndSettle();
      expect(find.text('Main Checking'), findsOneWidget);
      expect(container.read(activeMoneySourceProvider)(), checking.id);

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.byType(AppSheet), findsOneWidget);

      await tester.tapAt(const Offset(120, 120));
      await tester.pumpAndSettle();
      expect(find.byType(AppSheet), findsNothing);
      expect(find.text('Main Checking'), findsOneWidget);
      expect(container.read(activeMoneySourceProvider)(), checking.id);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountsScreen), findsOneWidget);
    },
    timeout: uiTestTimeout,
  );

  testWidgets(
    'returning to Money after leaving it from a scoped register shows the Accounts root',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          ...ledgerOverrides(buildLedger()),
          ...analysisBindings(),
          layoutModeProvider.overrideWithValue(LayoutMode.open),
        ],
      );
      addTearDown(container.dispose);
      selectDestination(container, ShellDestination.money);
      await pumpShellApp(
        tester,
        container,
        moneySourceId: container.read(activeMoneySourceProvider),
        bodies: {
          ShellDestination.money: (_) => const MoneyFlow(),
          ShellDestination.history: (_) => const SizedBox.shrink(),
        },
      );
      container
          .read(accountsViewModelProvider.notifier)
          .openAccount(checking.id);
      await tester.pumpAndSettle();
      expect(find.byType(AccountsScreen), findsNothing);

      selectDestination(container, ShellDestination.history);
      await tester.pumpAndSettle();
      selectDestination(container, ShellDestination.money);
      await tester.pumpAndSettle();

      expect(find.text('Money'), findsNWidgets(2));
      expect(find.byType(SegmentedControl<MoneySegment>), findsOneWidget);
      expect(find.byType(AccountsScreen), findsOneWidget);
      expect(container.read(activeMoneySourceProvider)(), isNull);
    },
    timeout: uiTestTimeout,
  );
}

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
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverrides(_retentionLedger()),
      ...analysisBindings(),
      analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
      layoutModeProvider.overrideWithValue(mode),
    ],
  );
  addTearDown(container.dispose);
  selectDestination(container, ShellDestination.money);
  await _pumpAccountsShell(tester, container);
  expect(find.byType(BudgetsFlow), findsNothing);
  container.read(moneySegmentProvider.notifier).value = MoneySegment.budgets;
  await tester.pumpAndSettle();
  container.read(selectedBudgetProvider.notifier).value = _retainedBudgetId;
  await tester.pumpAndSettle();
  final elements = _moneyFlowElements(tester);
  final context = tester.element(find.byType(AppShell));
  final route = pushShellSheet(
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
