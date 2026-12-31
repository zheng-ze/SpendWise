import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/event_bus.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/persistence/store/drift_ledger_store.dart'
    show PersistenceBarrierFailure;
import 'package:spendwise/persistence/store/persistence_processor.dart';
import 'package:test_support/test_support.dart';

import '../support/in_memory_ledger_store.dart';

class _GatedStore extends InMemoryLedgerStore {
  final Completer<void> gate = Completer<void>();

  @override
  Future<void> start() async {
    await gate.future;
    await super.start();
  }
}

class _FailingStore extends InMemoryLedgerStore {
  int attempts = 0;

  void Function()? duringFirstFlush;

  @override
  Future<void> flushNow() async {
    attempts++;
    if (attempts == 1) duringFirstFlush?.call();
    throw const PersistenceBarrierFailure('disk failure');
  }
}

void main() {
  test('flushUntilIdle throws when nothing new was published', () async {
    final store = _FailingStore();
    final processor = PersistenceProcessor(store: store, bus: EventBus());
    await processor.start();

    await expectLater(
      processor.flushUntilIdle(),
      throwsA(isA<PersistenceBarrierFailure>()),
    );
    expect(store.attempts, 1);
  });

  test('flushUntilIdle retries a failure that new writes followed', () async {
    final bus = EventBus();
    final store = _FailingStore();
    final processor = PersistenceProcessor(store: store, bus: bus);
    await processor.start();
    store.duringFirstFlush = () => bus.publish([UpsertAccount(testAccount())]);

    await expectLater(
      processor.flushUntilIdle(),
      throwsA(isA<PersistenceBarrierFailure>()),
    );
    expect(store.attempts, 2);
  });

  test('committedFactsReachTheStore', () async {
    final bus = EventBus();
    final store = InMemoryLedgerStore();
    final processor = PersistenceProcessor(store: store, bus: bus);
    await processor.start();

    final a = testAccount();
    final entry = Entry(
      date: DateTime.utc(2026),
      amount: Decimal.fromInt(100),
      name: 'x',
      sourceID: a.id,
    );
    bus.publish([UpsertAccount(a), UpsertEntry(entry)]);
    await processor.flush();

    final loaded = await store.load();
    expect(loaded.moneySources[a.id]?.asAccount, a);
    expect(loaded.entries[entry.id], entry);
  });

  test('laterUpsertWinsWhenBatchesArriveInOrder', () async {
    final bus = EventBus();
    final store = InMemoryLedgerStore();
    final processor = PersistenceProcessor(store: store, bus: bus);
    await processor.start();

    final first = testAccount(name: 'first');
    final renamed = Account(id: first.id, name: 'second', type: first.type);
    bus
      ..publish([UpsertAccount(first)])
      ..publish([UpsertAccount(renamed)]);
    await processor.flush();

    final loaded = await store.load();
    expect(loaded.moneySources[first.id]?.asAccount?.name, 'second');
  });

  test('ledgerMutationPersistsThroughTheBus', () async {
    final bus = EventBus();
    final store = InMemoryLedgerStore();
    final processor = PersistenceProcessor(store: store, bus: bus);
    await processor.start();
    final ledger = Ledger(bus: bus);

    final a = testAccount();
    ledger.commands.addAccount(a);
    final entry = Entry(
      date: DateTime.utc(2026),
      amount: Decimal.fromInt(-25),
      name: 'coffee',
      sourceID: a.id,
    );
    ledger.commands.addEntry(entry);
    await processor.flush();

    final loaded = await store.load();
    expect(loaded.moneySources[a.id]?.asAccount, a);
    expect(loaded.entries[entry.id], entry);
  });

  test('rejectedLedgerMutationReachesNothing', () async {
    final bus = EventBus();
    final store = InMemoryLedgerStore();
    final processor = PersistenceProcessor(store: store, bus: bus);
    await processor.start();
    final ledger = Ledger(bus: bus);

    expect(
      () => ledger.commands.addEntry(
        testEntry(sourceID: '4f2c1b90-3e5d-4a18-9c7b-6d0e2a1f8b43'),
      ),
      throwsA(isA<UnknownHolder>()),
    );
    await processor.flush();

    expect(store.enqueuedBatches, isEmpty);
    expect((await store.load()).entries, isEmpty);
  });

  test('disposeStopsForwardingToTheStore', () async {
    final bus = EventBus();
    final store = InMemoryLedgerStore();
    final processor = PersistenceProcessor(store: store, bus: bus);
    await processor.start();

    final before = testAccount(name: 'before');
    bus.publish([UpsertAccount(before)]);
    await processor.dispose();
    bus.publish([UpsertAccount(testAccount(name: 'after'))]);
    await processor.flush();

    expect(store.enqueuedBatches, [
      [UpsertAccount(before)],
    ]);
  });

  test('disposeIsIdempotent', () async {
    final bus = EventBus();
    final store = InMemoryLedgerStore();
    final processor = PersistenceProcessor(store: store, bus: bus);
    await processor.start();

    await processor.dispose();

    await expectLater(processor.dispose(), completes);
  });

  test('flushCompletesWithoutLosingPriorFacts', () async {
    final bus = EventBus();
    final store = InMemoryLedgerStore();
    final processor = PersistenceProcessor(store: store, bus: bus);
    await processor.start();

    final first = testAccount(name: 'first');
    bus.publish([UpsertAccount(first)]);
    await processor.flush();

    final second = testAccount(name: 'second');
    bus.publish([UpsertAccount(second)]);
    await processor.flush();

    final loaded = await store.load();
    expect(loaded.moneySources[first.id]?.asAccount, first);
    expect(loaded.moneySources[second.id]?.asAccount, second);
  });

  test('flushDrivesTheStoreToDurability', () async {
    final bus = EventBus();
    final store = InMemoryLedgerStore();
    final processor = PersistenceProcessor(store: store, bus: bus);
    await processor.start();

    final a = testAccount();
    bus.publish([UpsertAccount(a)]);

    expect((await store.load()).moneySources[a.id], isNull);
    await processor.flush();
    expect((await store.load()).moneySources[a.id]?.asAccount, a);
  });

  test('processorSubscribesBeforeStoreStartCompletes', () async {
    final bus = EventBus();
    final store = _GatedStore();
    final processor = PersistenceProcessor(store: store, bus: bus);

    final starting = processor.start();

    final early = testAccount(name: 'early');
    bus.publish([UpsertAccount(early)]);

    store.gate.complete();
    await starting;

    final late = testAccount(name: 'late');
    bus.publish([UpsertAccount(late)]);
    await processor.flush();

    final loaded = await store.load();
    expect(loaded.moneySources[early.id]?.asAccount, early);
    expect(loaded.moneySources[late.id]?.asAccount, late);
  });

  test('processorForwardsBatchesWithoutCoalescing', () async {
    final bus = EventBus();
    final store = InMemoryLedgerStore();
    final processor = PersistenceProcessor(store: store, bus: bus);
    await processor.start();

    final a = testAccount(name: 'a');
    final b = testAccount(name: 'b');
    bus
      ..publish([UpsertAccount(a)])
      ..publish([UpsertAccount(b), UpsertAccount(a)]);
    await processor.flush();

    expect(store.enqueuedBatches, [
      [UpsertAccount(a)],
      [UpsertAccount(b), UpsertAccount(a)],
    ]);
  });
}
