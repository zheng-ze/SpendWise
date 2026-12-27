import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/plans/plan_detail/plan_detail_screen.dart';
import 'package:spendwise/ui/plans/plan_list/plan_selection.dart';

import '../../../support/pane_fixture.dart';
import '../../../support/ui_test_timeout.dart';
import '../plans_host_support.dart';

Future<ProviderContainer> _pumpPhone(
  WidgetTester tester,
  Brightness brightness,
) => pumpPlansHost(
  tester,
  mode: LayoutMode.phone,
  ledger: buildPlansLedger(),
  brightness: brightness,
);

void main() {
  const brightness = Brightness.light;
  const suffix = 'light';

  testWidgets(
    'mo-plan-detail phone tapping a plan opens its detail page ($suffix)',
    (tester) async {
      final container = await _pumpPhone(tester, brightness);

      await tapPlan(tester, plansExpensePlan.id);

      expect(container.read(selectedPlanProvider), plansExpensePlan.id);
      expect(find.byType(PlanDetailScreen), findsOneWidget);
      expect(find.byKey(detailPaneKey), findsNothing);
    },
    timeout: uiTestTimeout,
  );

  testWidgets(
    'mo-plan-detail Back pops the page and clears the selection ($suffix)',
    (tester) async {
      final container = await _pumpPhone(tester, brightness);
      await tapPlan(tester, plansExpensePlan.id);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byType(PlanDetailScreen), findsNothing);
      expect(container.read(selectedPlanProvider), isNull);
    },
    timeout: uiTestTimeout,
  );

  testWidgets(
    'mo-plan-detail closes when the plan is deleted from the ledger ($suffix)',
    (tester) async {
      final container = await _pumpPhone(tester, brightness);
      await tapPlan(tester, plansExpensePlan.id);

      container.read(ledgerFixture)!.commands.deletePlan(plansExpensePlan.id);
      await tester.pumpAndSettle();

      expect(find.byType(PlanDetailScreen), findsNothing);
      expect(container.read(selectedPlanProvider), isNull);
    },
    timeout: uiTestTimeout,
  );

  testWidgets(
    'mo-plan-detail keeps the selection across fold and unfold ($suffix)',
    (tester) async {
      final container = await _pumpPhone(tester, brightness);
      await tapPlan(tester, plansExpensePlan.id);

      container.read(layoutModeFixture.notifier).state = LayoutMode.open;
      await tester.pumpAndSettle();
      expect(find.byType(PlanDetailScreen), findsNothing);
      expect(container.read(selectedPlanProvider), plansExpensePlan.id);

      container.read(layoutModeFixture.notifier).state = LayoutMode.phone;
      await tester.pumpAndSettle();
      expect(find.byType(PlanDetailScreen), findsOneWidget);
      expect(container.read(selectedPlanProvider), plansExpensePlan.id);
    },
    timeout: uiTestTimeout,
  );
}
