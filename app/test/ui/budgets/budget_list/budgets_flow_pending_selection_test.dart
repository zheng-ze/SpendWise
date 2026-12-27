import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/chart_colours_provider.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_flow.dart';

import '../../../support/ignore_entry.dart';
import '../../../support/ledger_overrides.dart';
import '../../../support/phone_shell.dart';
import '../../../support/ui_test_timeout.dart';

const _budgetID = 'b1';

final _budget = Budget(
  id: _budgetID,
  categoryID: null,
  limit: Decimal.parse('100'),
);

ProviderContainer _container() {
  final ledger = Ledger(state: LedgerState(budgets: {_budgetID: _budget}));
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverrides(ledger),
      chartColoursProvider.overrideWithValue(ChartColours.categoryColours),
      ...analysisBindings(),
      analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _mountFlow(
  WidgetTester tester,
  ProviderContainer container,
) async {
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
}

void main() {
  testWidgets('a request set before the flow mounts selects that budget', (
    tester,
  ) async {
    final container = _container();
    container.read(pendingBudgetSelectionProvider.notifier).value = _budgetID;

    await _mountFlow(tester, container);

    expect(container.read(selectedBudgetProvider), _budgetID);
    expect(container.read(pendingBudgetSelectionProvider), isNull);
  }, timeout: uiTestTimeout);

  testWidgets('a request set while the flow is mounted selects that budget', (
    tester,
  ) async {
    final container = _container();
    await _mountFlow(tester, container);

    container.read(pendingBudgetSelectionProvider.notifier).value = _budgetID;
    await tester.pumpAndSettle();

    expect(container.read(selectedBudgetProvider), _budgetID);
    expect(container.read(pendingBudgetSelectionProvider), isNull);
  }, timeout: uiTestTimeout);

  testWidgets('no request selects nothing', (tester) async {
    final container = _container();

    await _mountFlow(tester, container);

    expect(container.read(selectedBudgetProvider), isNull);
    expect(container.read(pendingBudgetSelectionProvider), isNull);
  }, timeout: uiTestTimeout);
}
