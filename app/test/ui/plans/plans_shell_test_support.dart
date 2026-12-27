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
import 'package:spendwise/ui/money/money_flow.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';

import '../../support/ledger_overrides.dart';
import '../../support/select_destination.dart';
import '../../support/shell_sheet_harness.dart';

final plansShellModeFixture = StateProvider<LayoutMode>(
  (ref) => LayoutMode.phone,
);

final plansShellLedgerFixture = StateProvider<Ledger?>((ref) => null);

final plansShellToday = DateTime.utc(2026, 3, 3);

final plansShellChecking = Account(
  id: 'a0000000-0000-0000-0000-000000000001',
  name: 'Checking',
  type: AccountType.checking,
);

final plansShellSavings = Account(
  id: 'a0000000-0000-0000-0000-000000000002',
  name: 'Savings',
  type: AccountType.savings,
);

final plansShellFitness = TransactionCategory(
  id: 'c0000000-0000-0000-0000-000000000001',
  name: 'Fitness',
  kind: CategoryKind.expense,
  colorHex: '#00AA00',
  includeInAnalysis: true,
  parentID: null,
  symbol: 'restaurant',
  lifecycle: LifecycleState.archived,
);

const plansShellWindow = Size(1024, 800);

RecurringPlan buildShellPlan({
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
    sourceID: plansShellChecking.id,
    destinationID: destinationID,
    categoryID: categoryID,
  ),
  frequency: RecurrenceFrequency.monthly,
  anchor: anchor,
  lastResolvedDate: subtractDays(anchor, 1),
);

final RecurringPlan plansShellExpensePlan = buildShellPlan(
  id: 'b0000000-0000-0000-0000-000000000001',
  name: 'Rent',
  amount: '-1200',
  anchor: DateTime.utc(2026, 3, 5),
);

final RecurringPlan plansShellIncomePlan = buildShellPlan(
  id: 'b0000000-0000-0000-0000-000000000002',
  name: 'Salary',
  amount: '3000',
  anchor: DateTime.utc(2026, 3, 25),
);

final RecurringPlan plansShellTransferPlan = buildShellPlan(
  id: 'b0000000-0000-0000-0000-000000000003',
  name: 'To savings',
  amount: '-500',
  anchor: DateTime.utc(2026, 3, 10),
  destinationID: plansShellSavings.id,
);

final RecurringPlan plansShellBinnedCategoryPlan = buildShellPlan(
  id: 'b0000000-0000-0000-0000-000000000004',
  name: 'Gym membership',
  amount: '-60',
  anchor: DateTime.utc(2026, 3, 7),
  categoryID: plansShellFitness.id,
);

Ledger buildPlansShellLedger({List<RecurringPlan>? plans}) {
  final coffee = Entry(
    date: DateTime.utc(2026, 3),
    amount: Decimal.parse('-5'),
    name: 'Coffee',
    sourceID: plansShellChecking.id,
  );
  return Ledger(
    state: LedgerState(
      moneySources: {
        plansShellChecking.id: MoneySource.account(plansShellChecking),
        plansShellSavings.id: MoneySource.account(plansShellSavings),
      },
      categories: {plansShellFitness.id: plansShellFitness},
      entries: {coffee.id: coffee},
      plans: {for (final plan in plans ?? _seededPlans) plan.id: plan},
    ),
  );
}

final List<RecurringPlan> _seededPlans = [
  plansShellIncomePlan,
  plansShellExpensePlan,
  plansShellTransferPlan,
];

Future<ProviderContainer> pumpPlansShell(
  WidgetTester tester, {
  required LayoutMode mode,
  required Ledger ledger,
  required Brightness brightness,
  Size size = plansShellWindow,
  List<Override> overrides = const [],
}) async {
  useShellWindow(tester, size);
  final ledgerSource = ledgerProvider.overrideWith(
    (ref) => ref.watch(plansShellLedgerFixture),
  );
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverridesFrom(ledgerSource),
      ...analysisBindings(),
      todayProvider.overrideWithValue(plansShellToday),
      layoutModeProvider.overrideWith(
        (ref) => ref.watch(plansShellModeFixture),
      ),
      moneySegmentProvider.overrideWithBuild((ref, _) => MoneySegment.plans),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  container.read(plansShellLedgerFixture.notifier).state = ledger;
  container.read(plansShellModeFixture.notifier).state = mode;
  selectDestination(container, ShellDestination.money);
  final bodies = <ShellDestination, WidgetBuilder>{
    ShellDestination.money: (_) => const MoneyFlow(),
  };
  await pumpShellApp(tester, container, bodies: bodies, brightness: brightness);
  return container;
}

Future<void> tapPlan(WidgetTester tester, String planID) async {
  await tester.tap(find.byKey(ValueKey('plan-$planID')));
  await tester.pumpAndSettle();
}
