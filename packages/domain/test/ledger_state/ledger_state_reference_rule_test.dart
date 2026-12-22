import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';

void main() {
  test(
    'purgeAccountWhoseEntriesOnlyReferenceItsPocketsKeepsItReferenceOnly',
    () {
      final ledger = LedgerState()
        ..addAccount(account(uuid(1)))
        ..addPocket(pocket(uuid(2)), uuid(1))
        ..addEntry(
          entry(id: uuid(3), amount: Decimal.fromInt(100), sourceID: uuid(2)),
        )
        ..deleteAccount(uuid(1))
        ..purgeAccount(uuid(1));

      expect(
        ledger.moneySources[uuid(1)]?.lifecycle,
        LifecycleState.referenceOnly,
      );
      expect(
        ledger.moneySources[uuid(2)]?.lifecycle,
        LifecycleState.referenceOnly,
      );
      expect(ledger.moneySources[uuid(1)]?.asAccount?.subPocketIDs, {uuid(2)});
    },
  );

  test('deletingLastDirectEntryKeepsAccountWhilePocketStillReferenced', () {
    final ledger = LedgerState()
      ..addAccount(account(uuid(1)))
      ..addPocket(pocket(uuid(2)), uuid(1))
      ..addAccount(account(uuid(5), name: 'other'))
      ..addEntry(
        entry(
          id: uuid(3),
          amount: Decimal.fromInt(-10),
          sourceID: uuid(1),
          destinationID: uuid(5),
        ),
      )
      ..addEntry(entry(id: uuid(4), sourceID: uuid(2)))
      ..deleteAccount(uuid(1))
      ..purgeAccount(uuid(1))
      ..deleteAccount(uuid(5))
      ..purgeAccount(uuid(5));

    final changes = ledger.deleteEntry(uuid(3));

    expect(
      ledger.moneySources[uuid(1)]?.lifecycle,
      LifecycleState.referenceOnly,
    );
    expect(
      ledger.moneySources[uuid(2)]?.lifecycle,
      LifecycleState.referenceOnly,
    );
    expect(ledger.moneySources[uuid(5)], isNull);
    expect(changes, contains(DeleteMoneySource(uuid(5))));
  });

  test('retargetingATransferOffItsDestinationRemovesTheDereferencedRow', () {
    final ledger = LedgerState()
      ..addAccount(account(uuid(1)))
      ..addAccount(account(uuid(2), name: 'other'))
      ..addAccount(account(uuid(5), name: 'dropped'))
      ..addEntry(
        entry(
          id: uuid(3),
          amount: Decimal.fromInt(10),
          sourceID: uuid(1),
          destinationID: uuid(5),
        ),
      )
      ..deleteAccount(uuid(5))
      ..purgeAccount(uuid(5));

    final changes = ledger.updateEntry(
      entry(
        id: uuid(3),
        amount: Decimal.fromInt(10),
        sourceID: uuid(1),
        destinationID: uuid(2),
      ),
    );

    expect(ledger.moneySources[uuid(5)], isNull);
    expect(changes, contains(DeleteMoneySource(uuid(5))));
  });

  test('lastPocketTombstoneCascadesToDereferencedParent', () {
    final ledger = LedgerState()
      ..addAccount(account(uuid(1)))
      ..addPocket(pocket(uuid(2)), uuid(1))
      ..addEntry(entry(id: uuid(3), sourceID: uuid(2)))
      ..deleteAccount(uuid(1))
      ..purgeAccount(uuid(1));

    final changes = ledger.deleteEntry(uuid(3));

    expect(changes, [
      DeleteEntry(uuid(3)),
      UpsertAccount(account(uuid(1), lifecycle: LifecycleState.referenceOnly)),
      DeleteMoneySource(uuid(2)),
      DeleteMoneySource(uuid(1)),
    ]);
    expect(ledger.moneySources, isEmpty);
  });
}
