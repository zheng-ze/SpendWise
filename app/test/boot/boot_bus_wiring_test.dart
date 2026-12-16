import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:test_support/test_support.dart';

import '../support/in_memory_ledger_store.dart';

Future<Ready> _bootReady(InMemoryLedgerStore store) async {
  final boot = AppBoot(
    now: () => DateTime.utc(2026),
    createStore: () async => store,
    seedChanges: () => const [],
  );
  await boot.start();
  return boot.phase as Ready;
}

void main() {
  test('theLedgerPublishesOntoTheBusTheProcessorSubscribedTo', () async {
    final store = InMemoryLedgerStore(hasSeeded: true);
    final ready = await _bootReady(store);

    expect(ready.ledger.bus, same(ready.persistence.bus));
  });

  test('theVeryFirstMutationAfterBootIsPersisted', () async {
    final store = InMemoryLedgerStore(hasSeeded: true);
    final ready = await _bootReady(store);

    final account = testAccount();
    ready.ledger.commands.addAccount(account);

    expect(store.enqueuedBatches, hasLength(1));
    expect(store.enqueuedBatches.single, hasLength(1));

    await ready.persistence.flush();
    expect(store.state.moneySources, contains(account.id));
  });

  test('everyMutationAfterBootReachesTheStoreInOrder', () async {
    final store = InMemoryLedgerStore(hasSeeded: true);
    final ready = await _bootReady(store);

    final account = testAccount();
    ready.ledger.commands.addAccount(account);
    final entry = testEntry(sourceID: account.id);
    ready.ledger.commands.addEntry(entry);
    await ready.persistence.flush();

    expect(store.enqueuedBatches, hasLength(2));
    expect(store.state.entries, contains(entry.id));
  });
}
