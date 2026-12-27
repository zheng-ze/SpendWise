import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/money/money_flow.dart';
import 'package:spendwise/ui/money/money_segment.dart';

import '../../support/pane_fixture.dart';
import '../../support/pump_app.dart';
import '../budgets/budget_host_support.dart';
import '../plans/plans_host_support.dart';

Override startingSegment(MoneySegment segment) =>
    moneySegmentProvider.overrideWithBuild((ref, _) => segment);

Future<void> pumpMoneyApp(
  WidgetTester tester,
  ProviderContainer container, {
  Size size = budgetWindow,
}) {
  useWindow(tester, size);
  return pumpWindowApp(tester, container, home: const MoneyFlow());
}

Future<ProviderContainer> pumpMoneyBudgets(
  WidgetTester tester, {
  required LayoutMode mode,
  Ledger? ledger,
}) async {
  final container = buildBudgetContainer(
    ledger: ledger ?? buildBudgetLedger(),
    overrides: [startingSegment(MoneySegment.budgets)],
  );
  container.read(layoutModeFixture.notifier).state = mode;
  await pumpMoneyApp(tester, container);
  return container;
}

Future<ProviderContainer> pumpMoneyPlans(
  WidgetTester tester, {
  required LayoutMode mode,
}) async {
  final container = buildPlansContainer(
    ledger: buildPlansLedger(),
    overrides: [startingSegment(MoneySegment.plans)],
  );
  container.read(layoutModeFixture.notifier).state = mode;
  await pumpMoneyApp(tester, container);
  return container;
}
