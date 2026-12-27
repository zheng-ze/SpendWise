import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/plans/plan_detail/plan_pane.dart';
import 'package:spendwise/ui/plans/plan_list/plans_flow.dart';

import '../../support/ledger_overrides.dart';
import '../../support/pump_app.dart';

final plansModeFixture = StateProvider<LayoutMode>((ref) => LayoutMode.phone);

final plansLedgerFixture = StateProvider<Ledger?>((ref) => null);

final plansToday = DateTime.utc(2026, 3, 3);

final plansChecking = Account(
  id: 'a0000000-0000-0000-0000-000000000001',
  name: 'Checking',
  type: AccountType.checking,
);

final plansSavings = Account(
  id: 'a0000000-0000-0000-0000-000000000002',
  name: 'Savings',
  type: AccountType.savings,
);

final plansFitness = TransactionCategory(
  id: 'c0000000-0000-0000-0000-000000000001',
  name: 'Fitness',
  kind: CategoryKind.expense,
  colorHex: '#00AA00',
  includeInAnalysis: true,
  parentID: null,
  symbol: 'restaurant',
  lifecycle: LifecycleState.archived,
);

const plansWindow = Size(1024, 800);

RecurringPlan buildTestPlan({
  required String id,
  required String name,
  required String amount,
  required DateTime anchor,
  String? destinationID,
  String? categoryID,
}) => RecurringPlan(
  id: id,
  template: EntryTemplate(
    amount: Decimal.parse(amount),
    name: name,
    sourceID: plansChecking.id,
    destinationID: destinationID,
    categoryID: categoryID,
  ),
  frequency: RecurrenceFrequency.monthly,
  anchor: anchor,
  lastResolvedDate: subtractDays(anchor, 1),
);

final RecurringPlan plansExpensePlan = buildTestPlan(
  id: 'b0000000-0000-0000-0000-000000000001',
  name: 'Rent',
  amount: '-1200',
  anchor: DateTime.utc(2026, 3, 5),
);

final RecurringPlan plansIncomePlan = buildTestPlan(
  id: 'b0000000-0000-0000-0000-000000000002',
  name: 'Salary',
  amount: '3000',
  anchor: DateTime.utc(2026, 3, 25),
);

final RecurringPlan plansTransferPlan = buildTestPlan(
  id: 'b0000000-0000-0000-0000-000000000003',
  name: 'To savings',
  amount: '-500',
  anchor: DateTime.utc(2026, 3, 10),
  destinationID: plansSavings.id,
);

final RecurringPlan plansBinnedCategoryPlan = buildTestPlan(
  id: 'b0000000-0000-0000-0000-000000000004',
  name: 'Gym membership',
  amount: '-60',
  anchor: DateTime.utc(2026, 3, 7),
  categoryID: plansFitness.id,
);

Ledger buildPlansLedger({List<RecurringPlan>? plans}) {
  final coffee = Entry(
    date: DateTime.utc(2026, 3),
    amount: Decimal.parse('-5'),
    name: 'Coffee',
    sourceID: plansChecking.id,
  );
  return Ledger(
    state: LedgerState(
      moneySources: {
        plansChecking.id: MoneySource.account(plansChecking),
        plansSavings.id: MoneySource.account(plansSavings),
      },
      categories: {plansFitness.id: plansFitness},
      entries: {coffee.id: coffee},
      plans: {for (final plan in plans ?? _seededPlans) plan.id: plan},
    ),
  );
}

final List<RecurringPlan> _seededPlans = [
  plansIncomePlan,
  plansExpensePlan,
  plansTransferPlan,
];

class PlansPaneHost extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pane = ref.watch(planPaneProvider);
    return PaneHost(
      pageBuilder: (_, _) => const PlansFlow(header: SizedBox.shrink()),
      detail: pane?.detail,
    );
  }
}

ProviderContainer buildPlansContainer({
  required Ledger ledger,
  List<Override> overrides = const [],
}) {
  final ledgerSource = ledgerProvider.overrideWith(
    (ref) => ref.watch(plansLedgerFixture),
  );
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverridesFrom(ledgerSource),
      ...analysisBindings(),
      todayProvider.overrideWithValue(plansToday),
      layoutModeProvider.overrideWith((ref) => ref.watch(plansModeFixture)),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  container.read(plansLedgerFixture.notifier).state = ledger;
  return container;
}

Future<ProviderContainer> pumpPlansHost(
  WidgetTester tester, {
  required LayoutMode mode,
  required Ledger ledger,
  required Brightness brightness,
  Size size = plansWindow,
  List<Override> overrides = const [],
}) async {
  useWindow(tester, size);
  final container = buildPlansContainer(ledger: ledger, overrides: overrides);
  container.read(plansModeFixture.notifier).state = mode;
  await pumpWindowApp(
    tester,
    container,
    home: const PlansPaneHost(),
    brightness: brightness,
  );
  return container;
}

Future<void> tapPlan(WidgetTester tester, String planID) async {
  await tester.tap(find.byKey(ValueKey('plan-$planID')));
  await tester.pumpAndSettle();
}
