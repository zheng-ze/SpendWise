import 'dart:async';

import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_screen.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';

import '../../../support/ignore_entry.dart';
import '../../../support/ledger_overrides.dart';

const detailBudgetID = 'b1';

Decimal dec(String value) => Decimal.parse(value);

final checkingAccount = Account(
  id: 'a0000000-0000-0000-0000-000000000010',
  name: 'Checking',
  type: AccountType.checking,
);

final savingsAccount = Account(
  id: 'a0000000-0000-0000-0000-000000000011',
  name: 'Savings',
  type: AccountType.savings,
  incomingTransfersAsExpenses: true,
);

final foodCategory = TransactionCategory(
  id: 'c0000000-0000-0000-0000-000000000001',
  name: 'Food',
  kind: CategoryKind.expense,
  colorHex: '#00AA00',
  includeInAnalysis: true,
  parentID: null,
  symbol: 'restaurant',
);

Budget detailBudget({
  String id = detailBudgetID,
  String? categoryID,
  Decimal? limit,
}) {
  return Budget(id: id, categoryID: categoryID, limit: limit ?? dec('100'));
}

Ledger detailLedger({
  List<Budget> budgets = const [],
  List<Entry> entries = const [],
}) {
  return Ledger(
    state: LedgerState(
      moneySources: {
        checkingAccount.id: MoneySource.account(checkingAccount),
        savingsAccount.id: MoneySource.account(savingsAccount),
      },
      categories: {foodCategory.id: foodCategory},
      entries: {for (final entry in entries) entry.id: entry},
      budgets: {for (final budget in budgets) budget.id: budget},
    ),
  );
}

class DetailClock {
  new(this.now);

  DateTime now;

  DateTime read() => now;
}

ProviderContainer detailContainer({
  required Ledger ledger,
  required DetailClock clock,
  AnalysisRunner? runner,
}) {
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverrides(ledger),
      ...analysisBindings(),
      clockProvider.overrideWithValue(clock.read),
      analysisComputeRunnerProvider.overrideWithValue(
        runner ?? syncComputeRunner,
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

ProviderSubscription<AsyncValue<BudgetDetailViewState>> keepDetailAlive(
  ProviderContainer container, {
  String budgetID = detailBudgetID,
}) {
  return container.listen(budgetDetailViewModelProvider(budgetID), (_, _) {});
}

BudgetDetailViewState detailState(
  ProviderContainer container, {
  String budgetID = detailBudgetID,
}) {
  return container.read(budgetDetailViewModelProvider(budgetID)).requireValue;
}

BudgetDetailContext detailContext(
  ProviderContainer container, {
  String budgetID = detailBudgetID,
}) {
  return container.read(budgetDetailContextProvider(budgetID));
}

Future<BudgetDetailViewState> settledDetail(
  ProviderContainer container, {
  String budgetID = detailBudgetID,
}) async {
  await pumpEventQueue();
  return detailState(container, budgetID: budgetID);
}

class GatedComputeRunner {
  Completer<void>? _gate;

  Future<List<AnalysisItem>> call(LedgerView state) async {
    await _gate?.future;
    return analysisItems(state);
  }

  void hold() => _gate = Completer<void>();

  void release() {
    _gate?.complete();
    _gate = null;
  }
}

Future<ProviderContainer> pumpDetailScreen(
  WidgetTester tester, {
  required Ledger ledger,
  AnalysisRunner? runner,
  EntryOpener onEntryOpened = ignoreEntry,
}) async {
  final container = await tester.runAsync(() async {
    final created = detailContainer(
      ledger: ledger,
      clock: DetailClock(DateTime.utc(2026, 10, 28)),
      runner: runner,
    );
    keepDetailAlive(created);
    await pumpEventQueue();
    return created;
  });
  expect(container, isNotNull);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container!,
      child: MaterialApp(
        home: BudgetDetailScreen(
          budgetID: detailBudgetID,
          onEntryOpened: onEntryOpened,
        ),
      ),
    ),
  );
  await tester.pump();
  return container;
}
