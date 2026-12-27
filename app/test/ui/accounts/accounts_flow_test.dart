import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/accounts/account_form/account_form.dart';
import 'package:spendwise/ui/accounts/account_form/account_form_logic.dart';
import 'package:spendwise/ui/accounts/account_form/account_form_view_model.dart';
import 'package:spendwise/ui/accounts/accounts_flow.dart';
import 'package:spendwise/ui/accounts/accounts_view_model.dart';
import 'package:spendwise/ui/common/pickers/two_column_picker_sheet.dart';

import '../../support/ledger_overrides.dart';
import '../../support/phone_shell.dart';
import '../../support/ui_test_timeout.dart';
import 'accounts_flow_fixture.dart';

const _midTransition = Duration(milliseconds: 50);

void main() {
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

  testWidgets('SourceEditRequested opens the edit sheet for that holder', (
    tester,
  ) async {
    final container = await pumpFlow(tester, buildAccountsLedger());

    container
        .read(accountsViewModelProvider.notifier)
        .requestSourceEdit(checking.id);
    await tester.pumpAndSettle();

    expect(find.text('Edit Account'), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('a closed account form sheet discards its draft', (tester) async {
    final container = await pumpFlow(tester, buildAccountsLedger());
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

  testWidgets(
    'ignores parent selection after the originating form route is removed',
    (tester) async {
      final container = await pumpFlow(tester, buildAccountsLedger());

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
}
