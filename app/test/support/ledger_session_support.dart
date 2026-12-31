import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger_session.dart';
import 'package:test_support/test_support.dart';

import 'boot_ready.dart';
import 'in_memory_ledger_store.dart';

LedgerState stateWithExpense() {
  final state = LedgerState();
  final account = testAccount();
  state.addAccount(account);
  final category = testCategory(name: 'food');
  state
    ..addCategory(category)
    ..addEntry(
      Entry(
        date: DateTime.utc(2026),
        amount: Decimal.fromInt(-10),
        name: 'lunch',
        sourceID: account.id,
        categoryID: category.id,
      ),
    );
  return state;
}

ProviderContainer sessionContainer(
  InMemoryLedgerStore store,
  AnalysisRunner runner,
) {
  return bootContainer(
    store.reopened,
    overrides: [
      analysisComputeRunnerProvider.overrideWithValue(runner),
      clockProvider.overrideWithValue(() => DateTime.utc(2026, 1, 15)),
    ],
  );
}

LedgerSession readySession(ProviderContainer container) {
  final session = container.read(ledgerSessionProvider);
  expect(session, isNotNull);
  if (session == null) {
    throw StateError('Expected a ready ledger session.');
  }
  return session;
}
