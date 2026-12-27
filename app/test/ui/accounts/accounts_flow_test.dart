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
const _closeRegister = 'Close register';

Widget _emptyRegister(
  String title,
  Set<String> scopeIDs,
  VoidCallback onEnded,
) => const SizedBox.shrink();

void main() {
  Future<ProviderContainer> pumpFlow(
    WidgetTester tester,
    Ledger ledger, {
    RegisterBuilder registerBuilder = _emptyRegister,
  }) async {
    final container = ProviderContainer(
      overrides: [...ledgerOverrides(ledger), ...analysisBindings()],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: phoneShell(
            AccountsFlow(
              header: const SizedBox.shrink(),
              registerBuilder: registerBuilder,
            ),
          ),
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

  testWidgets('opening a source asks the host for its register', (
    tester,
  ) async {
    final opened = <(String, Set<String>)>[];
    Widget record(String title, Set<String> ids, VoidCallback onEnded) {
      opened.add((title, ids));
      return TextButton(onPressed: onEnded, child: const Text(_closeRegister));
    }

    final container = await pumpFlow(
      tester,
      buildAccountsLedger(),
      registerBuilder: record,
    );
    final accounts = container.read(accountsViewModelProvider.notifier)
      ..toggleExpanded(checking.id);
    await tester.pumpAndSettle();

    final requests = [
      () => accounts.openAccount(checking.id),
      () => accounts.openAccountAlone(checking.id),
      () => accounts.openPocket(rentPocket.id),
    ];
    for (final request in requests) {
      request();
      await tester.pumpAndSettle();
      await tester.tap(find.text(_closeRegister));
      await tester.pumpAndSettle();
    }

    expect(opened.map((register) => register.$1), [
      checking.name,
      checking.name,
      rentPocket.name,
    ]);
    expect(opened[0].$2, {checking.id, rentPocket.id});
    expect(opened[1].$2, {checking.id});
    expect(opened[2].$2, {rentPocket.id});
    expect(find.text(_closeRegister), findsNothing);
  }, timeout: uiTestTimeout);
}
