import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/chart_colours_provider.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_limit_edit_sheet.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_flow.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_list_view_model.dart';

import '../../../support/ignore_entry.dart';
import '../../../support/ledger_overrides.dart';
import '../../../support/phone_shell.dart';
import '../../../support/ui_test_timeout.dart';
import '../budget_host_support.dart';

const _changeLimitLabel = 'Change limit';
const _limitEditor = BudgetLimitEditSheet;

final _budget = Budget(id: 'b1', categoryID: null, limit: Decimal.parse('100'));

Future<ProviderContainer> _pumpFlow(WidgetTester tester, Ledger ledger) async {
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverrides(ledger),
      chartColoursProvider.overrideWithValue(ChartColours.categoryColours),
      ...analysisBindings(),
      analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: phoneShell(
          const BudgetsFlow(
            header: SizedBox.shrink(),
            onEntryOpened: ignoreEntry,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _openDetail(
  WidgetTester tester,
  ProviderContainer container,
  String budgetID,
) async {
  container
      .read(budgetsListViewModelProvider.notifier)
      .requestBudgetDetail(budgetID);
  await tester.pumpAndSettle();
}

const _midTransition = Duration(milliseconds: 50);

void main() {
  testWidgets(
    'detail providers stay alive through route exit and then dispose',
    (tester) async {
      final ledger = Ledger(state: LedgerState(budgets: {_budget.id: _budget}));
      final container = await _pumpFlow(tester, ledger);
      await _openDetail(tester, container, _budget.id);

      await tester.pageBack();
      await tester.pump();
      await tester.pump(_midTransition);
      expect(
        container.read(budgetDetailViewModelProvider(_budget.id).exists),
        isTrue,
      );
      expect(
        container.read(budgetDetailContextProvider(_budget.id).exists),
        isTrue,
      );

      await tester.pumpAndSettle();
      expect(
        container.read(budgetDetailViewModelProvider(_budget.id).exists),
        isFalse,
      );
      expect(
        container.read(budgetDetailContextProvider(_budget.id).exists),
        isFalse,
      );
    },
    timeout: uiTestTimeout,
  );

  testWidgets(
    'a second edit request while the action sheet is open is dropped',
    (tester) async {
      final ledger = Ledger(state: LedgerState(budgets: {_budget.id: _budget}));
      final container = await _pumpFlow(tester, ledger);
      await _openDetail(tester, container, _budget.id);
      final detail = container.read(
        budgetDetailViewModelProvider(_budget.id).notifier,
      )..requestEdit();
      await tester.pumpAndSettle();
      detail.requestEdit();
      await tester.pumpAndSettle();
      expect(find.text(_changeLimitLabel), findsOneWidget);
      await chooseEditAction(tester, _changeLimitLabel);
      expect(find.byType(_limitEditor), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.byType(_limitEditor), findsNothing);
    },
    timeout: uiTestTimeout,
  );
}
