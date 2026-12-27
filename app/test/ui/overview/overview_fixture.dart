import 'package:analysis/summaries/today_summary.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/display_preference_bindings.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_attention_mapping.dart';
import 'package:spendwise/ui/overview/overview_card_statement_mapping.dart';
import 'package:spendwise/ui/overview/overview_insights_mapping.dart';
import 'package:spendwise/ui/overview/overview_pace_mapping.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';
import 'package:spendwise/ui/overview/overview_safe_to_spend_mapping.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';
import 'package:spendwise/ui/overview/overview_section_providers.dart';
import 'package:spendwise/ui/overview/overview_spending_over_time_mapping.dart';
import 'package:spendwise/ui/overview/overview_subscriptions_mapping.dart';
import 'package:spendwise/ui/overview/overview_top_categories_mapping.dart';

import '../../support/ledger_overrides.dart';

const checkingID = '11111111-1111-4111-8111-111111111111';
const savingsID = '22222222-2222-4222-8222-222222222222';
const cardID = '33333333-3333-4333-8333-333333333333';
const groceriesID = '44444444-4444-4444-8444-444444444444';
const salaryID = '55555555-5555-4555-8555-555555555555';

final TypeMatcher<SectionLoading<Object?>> isSectionLoading =
    isA<SectionLoading<Object?>>();
final TypeMatcher<SectionReady<Object?>> isSectionReady =
    isA<SectionReady<Object?>>();
final TypeMatcher<SectionFailed<Object?>> isSectionFailed =
    isA<SectionFailed<Object?>>();

final fixtureToday = DateTime.utc(2026, 10, 3);

final seedLimits = {'Dining': '350', 'Groceries': '450', 'Transport': '120'};

LedgerState seedWithBudgets(Map<String, String> limits) {
  final state = LedgerState();
  buildSeed(state, today: fixtureToday);
  for (final MapEntry(:key, :value) in limits.entries) {
    final category = state.categories.values.where((c) => c.name == key).first;
    state.addBudget(category.id, Decimal.parse(value));
  }
  return state;
}

String entryID(int n) =>
    'e0000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

LedgerState emptyState() {
  return LedgerState()
    ..addAccount(
      Account(id: checkingID, name: 'Checking', type: AccountType.checking),
    )
    ..addAccount(
      Account(id: savingsID, name: 'Savings', type: AccountType.savings),
    )
    ..addAccount(
      Account(
        id: cardID,
        name: 'Amex Card',
        type: AccountType.card,
        statementDay: 15,
      ),
    )
    ..addCategory(
      TransactionCategory(
        id: groceriesID,
        name: 'Groceries',
        kind: CategoryKind.expense,
        colorHex: '#29755E',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      ),
    )
    ..addCategory(
      TransactionCategory(
        id: salaryID,
        name: 'Salary',
        kind: CategoryKind.income,
        colorHex: '#28684F',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      ),
    );
}

Entry entry(
  int n,
  String amount,
  DateTime date, {
  String name = '',
  String sourceID = checkingID,
  String? destinationID,
  String? categoryID,
}) => Entry(
  id: entryID(n),
  amount: Decimal.parse(amount),
  name: name,
  sourceID: sourceID,
  destinationID: destinationID,
  categoryID: categoryID,
  date: date,
);

RecurringPlan monthlyPlan(String name, String amount, DateTime anchor) =>
    RecurringPlan(
      template: EntryTemplate(
        amount: Decimal.parse(amount),
        name: name,
        categoryID: Decimal.parse(amount) < Decimal.zero
            ? groceriesID
            : salaryID,
        sourceID: Decimal.parse(amount) < Decimal.zero ? cardID : checkingID,
      ),
      frequency: RecurrenceFrequency.monthly,
      anchor: anchor,
      lastResolvedDate: DateTime.utc(2026, 10),
    );

LedgerState defaultState() {
  return emptyState()
    ..addBudget(null, Decimal.parse('1200'))
    ..addEntry(
      entry(
        1,
        '3200.00',
        DateTime.utc(2026, 10, 3),
        name: 'Monthly pay',
        categoryID: salaryID,
      ),
    )
    ..addEntry(
      entry(
        2,
        '500.00',
        DateTime.utc(2026, 10, 3),
        name: 'To savings',
        destinationID: savingsID,
      ),
    )
    ..addEntry(
      entry(
        3,
        '-42.50',
        DateTime.utc(2026, 10, 3),
        name: 'Shop run',
        sourceID: cardID,
        categoryID: groceriesID,
      ),
    )
    ..addEntry(
      entry(
        4,
        '-3.20',
        DateTime.utc(2026, 10, 3),
        name: 'Snack',
        sourceID: cardID,
        categoryID: groceriesID,
      ),
    )
    ..addEntry(
      entry(
        5,
        '-8.00',
        DateTime.utc(2026, 10, 2),
        name: 'Yesterday bite',
        categoryID: groceriesID,
      ),
    )
    ..addEntry(
      entry(
        6,
        '-1200.00',
        DateTime.utc(2026, 11, 3),
        name: 'Rent',
        categoryID: groceriesID,
      ),
    )
    ..addPlan(monthlyPlan('Streaming', '-19.98', DateTime.utc(2026, 10, 20)))
    ..addPlan(monthlyPlan('Wages', '3200.00', DateTime.utc(2026, 10, 25)));
}

Future<void> settleAnalysis(ProviderContainer container, Ledger ledger) async {
  final cache = container.read(ledgerSessionProvider)!.analysisCache;
  for (var i = 0; i < 50 && cache.itemsSourceRevision != ledger.revision; i++) {
    await pumpEventQueue();
  }
  await pumpEventQueue();
}

ProviderContainer overviewContainer(
  Ledger ledger, {
  AnalysisRunner runner = syncComputeRunner,
  DisplayPreferences? preferences,
  DateTime Function()? clock,
  AnalysisReadsNotifier Function() analysis = AnalysisQueriesNotifier.new,
  List<Override> overrides = const [],
}) {
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverrides(ledger),
      ...displayPreferenceBindings,
      ...analysisBindings(notifier: analysis),
      analysisComputeRunnerProvider.overrideWithValue(runner),
      clockProvider.overrideWithValue(clock ?? () => fixtureToday),
      if (preferences != null)
        initialDisplayPreferencesProvider.overrideWithValue(preferences),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  return container;
}

class OverviewSnapshot {
  new(ProviderContainer container)
    : day = container.read(todayProvider),
      today = _read(container, overviewTodayProvider),
      recent = _read(container, overviewRecentProvider),
      recordedToday = _read(container, overviewRecordedTodayProvider),
      upcoming = _read(container, overviewUpcomingProvider),
      thisMonth = _read(container, overviewThisMonthProvider),
      budgetWatch = _read(container, overviewBudgetWatchProvider),
      insights = _read(container, overviewInsightsProvider),
      insightsSettledEmpty = _read(
        container,
        overviewInsightsSettledEmptyProvider,
      ),
      weekSoFar = _read(container, overviewWeekSoFarProvider),
      paceVsUsual = _read(container, overviewPaceProvider),
      subscriptions = _read(container, overviewSubscriptionsProvider),
      topCategories = _read(container, overviewTopCategoriesProvider),
      spendingOverTime = _read(container, overviewSpendingOverTimeProvider),
      safeToSpend = _read(container, overviewSafeToSpendProvider),
      cardStatements = _read(container, overviewCardStatementsProvider),
      accountBalances = _read(container, overviewAccountBalancesProvider),
      savingsPocket = _read(container, overviewSavingsPocketProvider),
      attention = _read(container, overviewAttentionProvider);

  final DateTime day;
  final SectionState<TodaySummary> today;
  final SectionState<List<OverviewEntryRow>> recent;
  final bool recordedToday;
  final SectionState<List<OverviewUpcomingRow>> upcoming;
  final SectionState<OverviewThisMonth> thisMonth;
  final SectionState<OverviewBudgetWatch> budgetWatch;
  final SectionState<OverviewInsights> insights;
  final bool insightsSettledEmpty;
  final SectionState<OverviewWeekSoFar> weekSoFar;
  final SectionState<OverviewPaceVsUsual> paceVsUsual;
  final SectionState<OverviewSubscriptions> subscriptions;
  final SectionState<OverviewTopCategories> topCategories;
  final SectionState<OverviewSpendingOverTime> spendingOverTime;
  final SectionState<OverviewSafeToSpend> safeToSpend;
  final SectionState<List<OverviewCardStatementRow>> cardStatements;
  final List<OverviewBalanceRow> accountBalances;
  final OverviewSavingsPocket? savingsPocket;
  final OverviewAttention? attention;

  static T _read<T>(
    ProviderContainer container,
    ProviderListenable<T> provider,
  ) => container.listen(provider, (_, _) {}).read();
}
