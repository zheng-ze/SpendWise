import 'dart:async';

import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/app_bindings.dart';
import 'package:spendwise/boot/app_boot_provider.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/boot/persistence_providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger_session.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_intent.dart';
import 'package:spendwise/ui/stats/trends/trends_view_model.dart';
import 'package:test_support/test_support.dart';

import '../support/boot_ready.dart';
import '../support/in_memory_ledger_store.dart';

LedgerState _stateWithExpense() {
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

class _ManualRunner {
  final List<Completer<List<AnalysisItem>>> pending = [];

  Future<List<AnalysisItem>> call(LedgerView state) {
    final completer = Completer<List<AnalysisItem>>();
    pending.add(completer);
    return completer.future;
  }
}

ProviderContainer _containerFor(
  InMemoryLedgerStore store,
  AnalysisRunner runner,
) {
  TestWidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer(
    overrides: [
      storeProvider.overrideWithValue(store),
      databaseConnectionProvider.overrideWith(
        (ref) async => NativeDatabase.memory(),
      ),
      ...appBindings(),
      analysisComputeRunnerProvider.overrideWithValue(runner),
      clockProvider.overrideWithValue(() => DateTime.utc(2026, 1, 15)),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

LedgerSession _readySession(ProviderContainer container) {
  final session = container.read(ledgerSessionProvider);
  expect(session, isNotNull);
  if (session == null) {
    throw StateError('Expected a ready ledger session.');
  }
  return session;
}

void main() {
  test('ledgerSessionProviderIsNullBeforeReady', () async {
    final container = _containerFor(
      InMemoryLedgerStore(hasSeeded: true),
      syncComputeRunner,
    );

    expect(container.read(ledgerProvider), isNull);
    expect(container.read(ledgerSessionProvider), isNull);

    await readyPhase(container);

    expect(container.read(ledgerSessionProvider), isNotNull);
  });

  test('sessionPairsTheReadyLedgerWithItsCache', () async {
    final container = _containerFor(
      InMemoryLedgerStore(hasSeeded: true),
      syncComputeRunner,
    );
    final ready = await readyPhase(container);

    final session = _readySession(container);

    expect(session.ledger, same(ready.ledger));
  });

  test('sameLedgerIdentityKeepsTheSameCacheInstance', () async {
    final container = _containerFor(
      InMemoryLedgerStore(hasSeeded: true),
      syncComputeRunner,
    );
    await readyPhase(container);

    final first = _readySession(container).analysisCache;
    final second = _readySession(container).analysisCache;

    expect(identical(first, second), isTrue);
  });

  test('bootRetryYieldsANewCacheAndOldWorkStaysInert', () async {
    final runner = _ManualRunner();
    final container = _containerFor(
      InMemoryLedgerStore(hasSeeded: true),
      runner.call,
    );
    final firstReady = await readyPhase(container);
    final oldCache = _readySession(container).analysisCache;
    var newNotifications = 0;

    unawaited(
      oldCache.refresh(
        firstReady.ledger.state,
        sourceRevision: firstReady.ledger.revision,
      ),
    );
    expect(runner.pending, hasLength(1));

    await container.read(appBootProvider.notifier).retry();
    await readyPhase(container);
    final newCache = _readySession(container).analysisCache
      ..addListener(() => newNotifications++);

    expect(identical(newCache, oldCache), isFalse);
    expect(() => oldCache.addListener(() {}), throwsFlutterError);

    runner.pending.single.complete([
      AnalysisItem(
        bucketID: null,
        amount: Decimal.fromInt(99),
        date: DateTime.utc(2026, 4, 7),
        kind: CategoryKind.expense,
      ),
    ]);
    await pumpEventQueue();

    expect(newCache.items, isEmpty);
    expect(newCache.itemsSourceRevision, -1);
    expect(newNotifications, 0);
  });

  test('trendsRebuildsAgainstTheReplacementSession', () async {
    final container = _containerFor(
      InMemoryLedgerStore(state: _stateWithExpense(), hasSeeded: true),
      syncComputeRunner,
    );
    await readyPhase(container);

    final before = await _openTrends(container);
    expect(before.value.headline.amount, r'-S$10.00');
    final oldCache = _readySession(container).analysisCache;
    await before.close();

    await container.read(appBootProvider.notifier).retry();
    final secondReady = await readyPhase(container);
    final newCache = _readySession(container).analysisCache;
    expect(identical(newCache, oldCache), isFalse);
    expect(() => oldCache.addListener(() {}), throwsFlutterError);

    final after = await _openTrends(container);
    expect(after.value.headline.amount, r'-S$10.00');
    secondReady.ledger.commands.addEntry(
      Entry(
        date: DateTime.utc(2026),
        amount: Decimal.fromInt(-5),
        name: 'coffee',
        sourceID: secondReady.ledger.state.moneySources.keys.single,
        categoryID: secondReady.ledger.state.categories.keys.single,
      ),
    );
    await pumpEventQueue();

    expect(newCache.items, hasLength(2));
    expect(after.value.headline.amount, r'-S$15.00');
    await after.close();
  });
}

class _TrendsSubscriptions {
  new(ProviderContainer container)
    : _intent = container.listen(trendsIntentProvider, (_, _) {}),
      _body = container.listen(trendsViewModelProvider, (_, _) {});

  final ProviderSubscription<TrendsIntent> _intent;
  final ProviderSubscription<AsyncValue<TrendsViewState>> _body;

  TrendsReadyBody get value =>
      _body.read().requireValue.body.valueOrNull! as TrendsReadyBody;

  Future<void> close() async {
    _intent.close();
    _body.close();
    await pumpEventQueue();
  }
}

Future<_TrendsSubscriptions> _openTrends(ProviderContainer container) async {
  final subscriptions = _TrendsSubscriptions(container);
  await pumpEventQueue();
  return subscriptions;
}
