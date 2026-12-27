import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/plans/plan_list/plan_selection.dart';

import '../../../support/pane_fixture.dart';
import '../../../support/ui_test_timeout.dart';
import '../plans_host_support.dart';

const LayoutMode _mode = LayoutMode.desktop;

Future<ProviderContainer> _pump(WidgetTester tester, Brightness brightness) =>
    pumpPlansHost(
      tester,
      mode: _mode,
      ledger: buildPlansLedger(),
      brightness: brightness,
    );

void main() {
  const brightness = Brightness.light;
  const suffix = 'light';

  testWidgets('mo-desk-plans desktop Close clears the selection ($suffix)', (
    tester,
  ) async {
    final container = await _pump(tester, brightness);
    await tapPlan(tester, plansExpensePlan.id);

    await tester.tap(find.byKey(detailCloseKey));
    await tester.pumpAndSettle();

    expect(container.read(selectedPlanProvider), isNull);
    expect(find.byKey(detailPaneKey), findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets(
    'mo-desk-plans desktop closes when the plan is deleted ($suffix)',
    (tester) async {
      final container = await _pump(tester, brightness);
      await tapPlan(tester, plansExpensePlan.id);

      container.read(ledgerFixture)!.commands.deletePlan(plansExpensePlan.id);
      await tester.pumpAndSettle();

      expect(container.read(selectedPlanProvider), isNull);
      expect(find.byKey(detailPaneKey), findsNothing);
    },
    timeout: uiTestTimeout,
  );
}
