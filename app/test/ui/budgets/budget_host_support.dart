import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/chart_colours_provider.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_pane.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_flow.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';

import '../../support/fixed_budgets_month_choice.dart';
import '../../support/ignore_entry.dart';
import '../../support/ledger_overrides.dart';
import '../../support/pump_app.dart';

final budgetModeFixture = StateProvider<LayoutMode>((ref) => LayoutMode.phone);

final budgetLedgerFixture = StateProvider<Ledger?>((ref) => null);

final budgetFood = TransactionCategory(
  id: 'c0000000-0000-0000-0000-000000000001',
  name: 'Food',
  kind: CategoryKind.expense,
  colorHex: '#00AA00',
  includeInAnalysis: true,
  parentID: null,
  symbol: 'restaurant',
);

final budgetAccount = Account(
  id: 'a0000000-0000-0000-0000-000000000001',
  name: 'Checking',
  type: AccountType.checking,
);

Budget buildTestBudget({
  required String id,
  String? categoryID,
  int limit = 100,
}) => Budget(id: id, categoryID: categoryID, limit: Decimal.fromInt(limit));

Ledger buildBudgetLedger() => Ledger(
  state: LedgerState(
    moneySources: {budgetAccount.id: MoneySource.account(budgetAccount)},
    categories: {budgetFood.id: budgetFood},
    budgets: {
      'b1': buildTestBudget(id: 'b1'),
      'b2': buildTestBudget(id: 'b2', categoryID: budgetFood.id, limit: 50),
    },
  ),
);

ProviderContainer buildBudgetContainer({
  required Ledger ledger,
  AnalysisRunner? runner,
  List<Override> overrides = const [],
}) {
  final ledgerSource = ledgerProvider.overrideWith(
    (ref) => ref.watch(budgetLedgerFixture),
  );
  final providerOverrides = <Override>[
    ...ledgerOverridesFrom(ledgerSource),
    ...analysisBindings(),
    chartColoursProvider.overrideWithValue(ChartColours.categoryColours),
    analysisComputeRunnerProvider.overrideWithValue(
      runner ?? syncComputeRunner,
    ),
    todayProvider.overrideWithValue(DateTime.utc(2026, 3, 3)),
    budgetsMonthChoiceProvider.overrideWith(
      () => FixedBudgetsMonthChoice(DateTime.utc(2026, 3)),
    ),
    layoutModeProvider.overrideWith((ref) => ref.watch(budgetModeFixture)),
    ...overrides,
  ];
  final container = ProviderContainer(overrides: providerOverrides);
  addTearDown(container.dispose);
  container.read(budgetLedgerFixture.notifier).state = ledger;
  return container;
}

const budgetWindow = Size(1024, 800);

class BudgetsPaneHost extends ConsumerWidget {
  const new({required this.onEntryOpened, super.key});

  final EntryOpener onEntryOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pane = ref.watch(budgetPaneProvider)?.call(onEntryOpened);
    return PaneHost(
      pageBuilder: (_, _) => BudgetsFlow(
        header: const SizedBox.shrink(),
        onEntryOpened: onEntryOpened,
      ),
      detail: pane?.detail,
    );
  }
}

Future<ProviderContainer> pumpBudgetHost(
  WidgetTester tester, {
  required LayoutMode mode,
  AnalysisRunner? runner,
  Ledger? ledger,
  TargetPlatform? platform,
}) async {
  useWindow(tester, budgetWindow);
  final facts = platform == null
      ? null
      : PlatformInfo(isWeb: false, targetPlatform: platform);
  final container = buildBudgetContainer(
    ledger: ledger ?? buildBudgetLedger(),
    runner: runner,
    overrides: [
      if (facts != null) platformInfoProvider.overrideWithValue(facts),
    ],
  );
  container.read(budgetModeFixture.notifier).state = mode;
  await pumpWindowApp(
    tester,
    container,
    home: const BudgetsPaneHost(onEntryOpened: ignoreEntry),
  );
  return container;
}

Future<void> chooseEditAction(WidgetTester tester, String label) async {
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> tapBudget(WidgetTester tester, String budgetID) async {
  await tester.tap(find.byKey(ValueKey('budget-$budgetID')));
  await tester.pumpAndSettle();
}
