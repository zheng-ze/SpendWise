import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';

void main() {
  late LedgerState ledger;

  setUp(() {
    ledger = LedgerState()
      ..addAccount(account(uuid(1), name: 'a'))
      ..addAccount(account(uuid(2), name: 'b'))
      ..addCategory(category(uuid(3)));
  });

  group('entry validation', () {
    test('a zero amount throws', () {
      expect(
        () => ledger.addEntry(entry(amount: Decimal.zero, sourceID: uuid(1))),
        throwsA(const ZeroAmount()),
      );
      expect(ledger.entries, isEmpty);
    });

    test('an unknown source throws unknownHolder', () {
      expect(
        () => ledger.addEntry(entry(sourceID: uuid(9))),
        throwsA(UnknownHolder(uuid(9))),
      );
      expect(ledger.entries, isEmpty);
    });

    test('a self transfer is accepted and stored', () {
      ledger.addEntry(
        entry(
          amount: Decimal.fromInt(10),
          sourceID: uuid(1),
          destinationID: uuid(1),
        ),
      );

      final stored = ledger.entries.values.single;

      expect(stored.sourceID, uuid(1));
      expect(stored.destinationID, uuid(1));
      expect(stored.amount, Decimal.fromInt(10));
    });

    test('a self transfer contributes zero to the balance', () {
      ledger.addEntry(
        entry(
          amount: Decimal.fromInt(10),
          sourceID: uuid(1),
          destinationID: uuid(1),
        ),
      );

      expect(
        Accounting.balance(
          of: uuid(1),
          entries: ledger.entries.values.toList(),
          sourceIDs: ledger.moneySources.keys.toSet(),
        ),
        Decimal.zero,
      );
    });

    test('an unknown category throws unknownCategory', () {
      expect(
        () => ledger.addEntry(entry(sourceID: uuid(1), categoryID: uuid(9))),
        throwsA(UnknownCategory(uuid(9))),
      );
      expect(ledger.entries, isEmpty);
    });

    test('zero amount beats an unknown source', () {
      expect(
        () => ledger.addEntry(entry(amount: Decimal.zero, sourceID: uuid(9))),
        throwsA(const ZeroAmount()),
      );
      expect(ledger.entries, isEmpty);
    });

    test(
      'a categorised transfer with a bad destination is a kind mismatch',
      () {
        expect(
          () => ledger.addEntry(
            entry(
              amount: Decimal.fromInt(10),
              sourceID: uuid(1),
              destinationID: uuid(9),
              categoryID: uuid(3),
            ),
          ),
          throwsA(const CategoryKindMismatch()),
        );
        expect(ledger.entries, isEmpty);
      },
    );

    test('a transfer may not carry a category', () {
      expect(
        () => ledger.addEntry(
          entry(
            amount: Decimal.fromInt(50),
            sourceID: uuid(1),
            destinationID: uuid(2),
            categoryID: uuid(3),
          ),
        ),
        throwsA(const CategoryKindMismatch()),
      );
      expect(ledger.entries, isEmpty);
    });

    test('an update may not turn a categorised entry into a transfer', () {
      ledger.addEntry(
        entry(id: uuid(4), sourceID: uuid(1), categoryID: uuid(3)),
      );

      expect(
        () => ledger.updateEntry(
          entry(
            id: uuid(4),
            amount: Decimal.fromInt(50),
            sourceID: uuid(1),
            destinationID: uuid(2),
            categoryID: uuid(3),
          ),
        ),
        throwsA(const CategoryKindMismatch()),
      );
      expect(ledger.entries[uuid(4)]?.destinationID, isNull);
    });

    test('an unknown destination throws unknownHolder', () {
      expect(
        () => ledger.addEntry(
          entry(
            amount: Decimal.fromInt(10),
            sourceID: uuid(1),
            destinationID: uuid(9),
          ),
        ),
        throwsA(UnknownHolder(uuid(9))),
      );
      expect(ledger.entries, isEmpty);
    });
  });

  group('transfer storage', () {
    test('a negative transfer normalizes and swaps endpoints', () {
      final changes = ledger.addEntry(
        entry(
          id: uuid(4),
          amount: Decimal.fromInt(-100),
          sourceID: uuid(1),
          destinationID: uuid(2),
        ),
      );

      final stored = ledger.entries[uuid(4)]!;
      expect(stored.amount, Decimal.fromInt(100));
      expect(stored.sourceID, uuid(2));
      expect(stored.destinationID, uuid(1));
      expect(changes, [UpsertEntry(stored)]);
    });

    test('a positive transfer is stored unchanged', () {
      final given = entry(
        id: uuid(4),
        amount: Decimal.fromInt(100),
        sourceID: uuid(1),
        destinationID: uuid(2),
      );
      ledger.addEntry(given);

      expect(ledger.entries[uuid(4)], given);
    });
  });

  group('opening balance', () {
    test('is excluded from analysis and carries no category', () {
      final changes = ledger.setOpeningBalance(
        Decimal.fromInt(250),
        uuid(1),
        date: DateTime.utc(2026),
      );

      final stored = ledger.entries.values.single;
      expect(stored.amount, Decimal.fromInt(250));
      expect(stored.name, 'Opening balance');
      expect(stored.categoryID, isNull);
      expect(stored.destinationID, isNull);
      expect(stored.includeInAnalysis, isFalse);
      expect(changes, [UpsertEntry(stored)]);
    });

    test('a negative opening balance keeps its sign', () {
      ledger.setOpeningBalance(
        date: DateTime.utc(2026),
        Decimal.fromInt(-250),
        uuid(1),
      );

      expect(ledger.entries.values.single.amount, Decimal.fromInt(-250));
    });

    test('zero records nothing', () {
      final changes = ledger.setOpeningBalance(
        date: DateTime.utc(2026),
        Decimal.zero,
        uuid(1),
      );

      expect(changes, isEmpty);
      expect(ledger.entries, isEmpty);
    });

    test('an unknown holder throws even at zero', () {
      expect(
        () => ledger.setOpeningBalance(
          date: DateTime.utc(2026),
          Decimal.zero,
          uuid(9),
        ),
        throwsA(UnknownHolder(uuid(9))),
      );
    });
  });

  group('addEntry', () {
    test('emits an upsert of the stored entry', () {
      final given = entry(id: uuid(4), sourceID: uuid(1));
      final changes = ledger.addEntry(given);

      expect(changes, [UpsertEntry(given)]);
      expect(ledger.entries[uuid(4)], given);
    });

    test('rejects a duplicate id', () {
      ledger.addEntry(entry(id: uuid(4), sourceID: uuid(1)));

      expect(
        () => ledger.addEntry(entry(id: uuid(4), sourceID: uuid(2))),
        throwsA(IdCollision(uuid(4))),
      );
      expect(ledger.entries[uuid(4)]?.sourceID, uuid(1));
    });
  });

  group('updateEntry', () {
    test('overwrites the same id', () {
      ledger.addEntry(entry(id: uuid(4), sourceID: uuid(1)));
      final changes = ledger.updateEntry(
        entry(id: uuid(4), amount: Decimal.fromInt(-99), sourceID: uuid(1)),
      );

      expect(ledger.entries, hasLength(1));
      expect(ledger.entries[uuid(4)]?.amount, Decimal.fromInt(-99));
      expect(changes, [UpsertEntry(ledger.entries[uuid(4)]!)]);
    });

    test('moves the money when the source changes', () {
      ledger
        ..addEntry(entry(id: uuid(4), sourceID: uuid(1)))
        ..updateEntry(entry(id: uuid(4), sourceID: uuid(2)));

      expect(ledger.entries[uuid(4)]?.sourceID, uuid(2));
    });

    test('revalidates new holders and leaves the original untouched', () {
      ledger.addEntry(entry(id: uuid(4), sourceID: uuid(1)));

      expect(
        () => ledger.updateEntry(entry(id: uuid(4), sourceID: uuid(9))),
        throwsA(UnknownHolder(uuid(9))),
      );
      expect(ledger.entries[uuid(4)]?.sourceID, uuid(1));
    });

    test('can change the category', () {
      ledger
        ..addCategory(category(uuid(5), name: 'other'))
        ..addEntry(entry(id: uuid(4), sourceID: uuid(1), categoryID: uuid(3)))
        ..updateEntry(
          entry(id: uuid(4), sourceID: uuid(1), categoryID: uuid(5)),
        );

      expect(ledger.entries[uuid(4)]?.categoryID, uuid(5));
    });

    group('the prior-reference exemption', () {
      test('an edit keeps a source archived since the entry was made', () {
        ledger
          ..addEntry(entry(id: uuid(4), sourceID: uuid(1)))
          ..deleteAccount(uuid(1));

        final changes = ledger.updateEntry(
          entry(id: uuid(4), amount: Decimal.fromInt(-99), sourceID: uuid(1)),
        );

        expect(ledger.entries[uuid(4)]?.amount, Decimal.fromInt(-99));
        expect(changes, [UpsertEntry(ledger.entries[uuid(4)]!)]);
      });

      test('a new entry on that same archived source is refused', () {
        ledger
          ..addEntry(entry(id: uuid(4), sourceID: uuid(1)))
          ..deleteAccount(uuid(1));

        expect(
          () => ledger.addEntry(entry(id: uuid(5), sourceID: uuid(1))),
          throwsA(InactiveReference(uuid(1))),
        );
        expect(ledger.entries[uuid(5)], isNull);
      });

      test('an edit keeps a destination archived since the entry was made', () {
        ledger
          ..addEntry(
            entry(
              id: uuid(4),
              amount: Decimal.fromInt(50),
              sourceID: uuid(1),
              destinationID: uuid(2),
            ),
          )
          ..deleteAccount(uuid(2));

        final changes = ledger.updateEntry(
          entry(
            id: uuid(4),
            amount: Decimal.fromInt(75),
            sourceID: uuid(1),
            destinationID: uuid(2),
          ),
        );

        expect(ledger.entries[uuid(4)]?.amount, Decimal.fromInt(75));
        expect(changes, [UpsertEntry(ledger.entries[uuid(4)]!)]);
      });

      test('a new entry on that same archived destination is refused', () {
        ledger
          ..addEntry(
            entry(
              id: uuid(4),
              amount: Decimal.fromInt(50),
              sourceID: uuid(1),
              destinationID: uuid(2),
            ),
          )
          ..deleteAccount(uuid(2));

        expect(
          () => ledger.addEntry(
            entry(
              id: uuid(5),
              amount: Decimal.fromInt(50),
              sourceID: uuid(1),
              destinationID: uuid(2),
            ),
          ),
          throwsA(InactiveReference(uuid(2))),
        );
        expect(ledger.entries[uuid(5)], isNull);
      });
    });

    test('throws unknownEntry for a missing id', () {
      expect(
        () => ledger.updateEntry(entry(id: uuid(4), sourceID: uuid(1))),
        throwsA(UnknownEntry(uuid(4))),
      );
      expect(ledger.entries, isEmpty);
    });
  });

  group('deleteEntry', () {
    test('removes only that entry', () {
      ledger
        ..addEntry(entry(id: uuid(4), sourceID: uuid(1)))
        ..addEntry(entry(id: uuid(5), sourceID: uuid(2)));
      final changes = ledger.deleteEntry(uuid(4));

      expect(ledger.entries.keys, [uuid(5)]);
      expect(changes, [DeleteEntry(uuid(4))]);
    });

    test('a missing id is a no-op', () {
      expect(ledger.deleteEntry(uuid(9)), isEmpty);
    });
  });

  group('system entries', () {
    test(
      'setOpeningBalance stamps the entry with the opening balance kind',
      () {
        ledger.setOpeningBalance(
          date: DateTime.utc(2026),
          Decimal.fromInt(250),
          uuid(1),
        );

        expect(
          ledger.entries.values.single.systemKind,
          SystemEntryKind.openingBalance,
        );
      },
    );

    for (final kind in SystemEntryKind.values) {
      test(
        'updateEntry on a ${kind.code} entry with a changed name throws',
        () {
          ledger.addEntry(
            Entry(
              date: DateTime.utc(2026),
              id: uuid(4),
              amount: Decimal.fromInt(250),
              name: 'Opening balance',
              sourceID: uuid(1),
              includeInAnalysis: false,
              systemKind: kind,
            ),
          );

          expect(
            () => ledger.updateEntry(
              entry(id: uuid(4), name: 'Renamed', sourceID: uuid(1)),
            ),
            throwsA(SystemEntryLocked(uuid(4))),
          );
          expect(ledger.entries[uuid(4)]?.name, 'Opening balance');
        },
      );

      test('updateEntry on a ${kind.code} entry given a category throws', () {
        ledger.addEntry(
          Entry(
            date: DateTime.utc(2026),
            id: uuid(4),
            amount: Decimal.fromInt(250),
            name: 'Opening balance',
            sourceID: uuid(1),
            includeInAnalysis: false,
            systemKind: kind,
          ),
        );

        expect(
          () => ledger.updateEntry(
            entry(
              id: uuid(4),
              name: 'Opening balance',
              amount: Decimal.fromInt(250),
              sourceID: uuid(1),
              categoryID: uuid(3),
            ),
          ),
          throwsA(SystemEntryLocked(uuid(4))),
        );
        expect(ledger.entries[uuid(4)]?.categoryID, isNull);
      });

      test(
        'updateEntry on a ${kind.code} entry with includeInAnalysis flipped throws',
        () {
          ledger.addEntry(
            Entry(
              date: DateTime.utc(2026),
              id: uuid(4),
              amount: Decimal.fromInt(250),
              name: 'Opening balance',
              sourceID: uuid(1),
              includeInAnalysis: false,
              systemKind: kind,
            ),
          );

          expect(
            () => ledger.updateEntry(
              entry(
                id: uuid(4),
                name: 'Opening balance',
                amount: Decimal.fromInt(250),
                sourceID: uuid(1),
              ),
            ),
            throwsA(SystemEntryLocked(uuid(4))),
          );
          expect(ledger.entries[uuid(4)]?.includeInAnalysis, isFalse);
        },
      );

      test(
        'updateEntry on a ${kind.code} entry with a changed amount succeeds',
        () {
          ledger
            ..addEntry(
              Entry(
                date: DateTime.utc(2026),
                id: uuid(4),
                amount: Decimal.fromInt(250),
                name: 'Opening balance',
                sourceID: uuid(1),
                includeInAnalysis: false,
                systemKind: kind,
              ),
            )
            ..updateEntry(
              Entry(
                date: DateTime.utc(2026),
                id: uuid(4),
                amount: Decimal.fromInt(300),
                name: 'Opening balance',
                sourceID: uuid(1),
                includeInAnalysis: false,
                systemKind: kind,
              ),
            );
          expect(ledger.entries[uuid(4)]?.amount, Decimal.fromInt(300));
        },
      );

      test(
        'updateEntry on a ${kind.code} entry with only the date changed succeeds',
        () {
          ledger
            ..addEntry(
              Entry(
                id: uuid(4),
                date: DateTime.utc(2026),
                amount: Decimal.fromInt(250),
                name: 'Opening balance',
                sourceID: uuid(1),
                includeInAnalysis: false,
                systemKind: kind,
              ),
            )
            ..updateEntry(
              Entry(
                id: uuid(4),
                date: DateTime.utc(2026, 2),
                amount: Decimal.fromInt(250),
                name: 'Opening balance',
                sourceID: uuid(1),
                includeInAnalysis: false,
                systemKind: kind,
              ),
            );

          expect(ledger.entries[uuid(4)]?.date, DateTime.utc(2026, 2));
        },
      );

      test('deleteEntry on a ${kind.code} entry succeeds and removes it', () {
        ledger.addEntry(
          Entry(
            date: DateTime.utc(2026),
            id: uuid(4),
            amount: Decimal.fromInt(250),
            name: 'Opening balance',
            sourceID: uuid(1),
            includeInAnalysis: false,
            systemKind: kind,
          ),
        );

        final changes = ledger.deleteEntry(uuid(4));
        expect(changes, [DeleteEntry(uuid(4))]);
        expect(ledger.entries.containsKey(uuid(4)), isFalse);
      });
    }

    test('a normal user entry is unaffected by the system entry guards', () {
      ledger
        ..addEntry(entry(id: uuid(4), sourceID: uuid(1)))
        ..updateEntry(
          entry(
            id: uuid(4),
            name: 'Renamed',
            amount: Decimal.fromInt(-99),
            sourceID: uuid(1),
          ),
        );
      expect(ledger.entries[uuid(4)]?.name, 'Renamed');

      final changes = ledger.deleteEntry(uuid(4));
      expect(changes, [DeleteEntry(uuid(4))]);
      expect(ledger.entries.containsKey(uuid(4)), isFalse);
    });
  });
}
