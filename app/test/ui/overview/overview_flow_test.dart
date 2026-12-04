import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/overview/overview_flow.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';

import '../../support/shell_sheet_harness.dart';
import '../../support/ui_test_timeout.dart';
import 'overview_fixture.dart';

void main() {
  testWidgets(
    'an Add a plan request calls onAddPlanSelected once and clears the step',
    (tester) async {
      var addPlanCalls = 0;
      var plansCalls = 0;
      final container = await _pumpFlow(
        tester,
        onAddPlanSelected: () => addPlanCalls++,
        onPlansSelected: () => plansCalls++,
      );

      container.read(overviewViewModelProvider.notifier).requestAddPlan();
      await tester.pumpAndSettle();

      expect(addPlanCalls, 1);
      expect(plansCalls, 0);
      expect(container.read(overviewViewModelProvider).value?.step, isNull);
    },
    timeout: uiTestTimeout,
  );
}

Future<ProviderContainer> _pumpFlow(
  WidgetTester tester, {
  required void Function() onAddPlanSelected,
  required void Function() onPlansSelected,
}) async {
  final ledger = Ledger(state: defaultState());
  final container = overviewContainer(ledger);
  await pumpShellApp(
    tester,
    container,
    bodies: {
      ShellDestination.overview: (_) => OverviewFlow(
        onHistorySelected: () {},
        onBudgetsSelected: () {},
        onTrendsSelected: () {},
        onPlansSelected: onPlansSelected,
        onAddPlanSelected: onAddPlanSelected,
        onBudgetSelected: (_) {},
      ),
    },
  );
  await tester.runAsync(() => settleAnalysis(container, ledger));
  await tester.pumpAndSettle();
  return container;
}
