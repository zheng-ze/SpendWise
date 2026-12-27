import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/ui/accounts/accounts_screen.dart';
import 'package:spendwise/ui/accounts/accounts_view_model.dart';
import 'package:spendwise/ui/common/inputs/segmented_control.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/money/money_flow.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';

import '../../support/ledger_overrides.dart';
import '../../support/select_destination.dart';
import '../../support/shell_sheet_harness.dart';
import '../../support/ui_test_timeout.dart';
import '../accounts/accounts_flow_fixture.dart';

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

void main() {
  testWidgets(
    'scoped Transactions route survives Add presentation changes and Back',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late ProviderContainer container;
      container = ProviderContainer(
        overrides: [
          ...ledgerOverrides(buildAccountsLedger()),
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
          ...ledgerOverrides(buildAccountsLedger()),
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
