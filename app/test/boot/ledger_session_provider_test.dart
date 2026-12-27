import 'dart:async';

import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/app_boot_provider.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/ledger/analysis_cache.dart';

import '../support/boot_ready.dart';
import '../support/in_memory_ledger_store.dart';
import '../support/ledger_session_support.dart';

class _ManualRunner {
  final List<Completer<List<AnalysisItem>>> pending = [];

  Future<List<AnalysisItem>> call(LedgerView state) {
    final completer = Completer<List<AnalysisItem>>();
    pending.add(completer);
    return completer.future;
  }
}

void main() {
  test('ledgerSessionProviderIsNullBeforeReady', () async {
    final container = sessionContainer(
      InMemoryLedgerStore(hasSeeded: true),
      syncComputeRunner,
    );

    expect(container.read(ledgerProvider), isNull);
    expect(container.read(ledgerSessionProvider), isNull);

    await readyPhase(container);

    expect(container.read(ledgerSessionProvider), isNotNull);
  });

  test('sessionPairsTheReadyLedgerWithItsCache', () async {
    final container = sessionContainer(
      InMemoryLedgerStore(hasSeeded: true),
      syncComputeRunner,
    );
    final ready = await readyPhase(container);

    final session = readySession(container);

    expect(session.ledger, same(ready.ledger));
  });

  test('sameLedgerIdentityKeepsTheSameCacheInstance', () async {
    final container = sessionContainer(
      InMemoryLedgerStore(hasSeeded: true),
      syncComputeRunner,
    );
    await readyPhase(container);

    final first = readySession(container).analysisCache;
    final second = readySession(container).analysisCache;

    expect(identical(first, second), isTrue);
  });

  test('bootRetryYieldsANewCacheAndOldWorkStaysInert', () async {
    final runner = _ManualRunner();
    final container = sessionContainer(
      InMemoryLedgerStore(hasSeeded: true),
      runner.call,
    );
    final firstReady = await readyPhase(container);
    final oldCache = readySession(container).analysisCache;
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
    final newCache = readySession(container).analysisCache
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
}
