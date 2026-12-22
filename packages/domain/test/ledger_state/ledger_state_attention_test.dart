import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';

void main() {
  final accountID = uuid(1);
  final otherAccountID = uuid(2);
  final expenseCategoryID = uuid(3);
  final incomeCategoryID = uuid(4);
  final entryOneID = uuid(11);
  final entryTwoID = uuid(12);
  final entryThreeID = uuid(13);
  final excludedCategoryID = uuid(5);
  final missingCategoryID = uuid(99);

  final earlier = DateTime.utc(2026, 3, 2);
  final later = DateTime.utc(2026, 3, 9);

  LedgerState seeded() {
    final state = LedgerState()
      ..addAccount(account(accountID))
      ..addAccount(account(otherAccountID))
      ..addCategory(category(expenseCategoryID))
      ..addCategory(category(incomeCategoryID, kind: CategoryKind.income));
    return state;
  }

  LedgerState replayed(Entry stored) => LedgerState(
    moneySources: {accountID: MoneySource.account(account(accountID))},
    entries: {stored.id: stored},
  );

  Entry uncategorizedExpense(String id, {DateTime? date, String name = 'e'}) =>
      entry(
        id: id,
        date: date ?? earlier,
        amount: Decimal.fromInt(-10),
        name: name,
        sourceID: accountID,
      );

  group('attentionItems', () {
    test('is empty when the ledger has no entries', () {
      expect(seeded().attentionItems(), isEmpty);
    });

    test('is empty when every entry has a category', () {
      final state = seeded()
        ..addEntry(
          entry(
            id: entryOneID,
            categoryID: expenseCategoryID,
            sourceID: accountID,
          ),
        );

      expect(state.attentionItems(), isEmpty);
    });

    test('reports an expense without a category with its fix', () {
      final state = seeded()
        ..addEntry(
          uncategorizedExpense(entryOneID, date: later, name: 'Lunch'),
        );

      final items = state.attentionItems();

      expect(items, [
        EntryWithoutCategory(
          entryID: entryOneID,
          name: 'Lunch',
          amount: Decimal.fromInt(-10),
          date: later,
        ),
      ]);
      expect(items.single.fix, AttentionFix.chooseCategory);
    });

    test('reports an income entry without a category', () {
      final state = seeded()
        ..addEntry(
          entry(
            id: entryOneID,
            amount: Decimal.fromInt(50),
            sourceID: accountID,
          ),
        );

      expect(state.attentionItems().single, isA<EntryWithoutCategory>());
    });

    test('reports an entry whose category no longer exists', () {
      final state = replayed(
        entry(
          id: entryOneID,
          categoryID: missingCategoryID,
          sourceID: accountID,
        ),
      );

      expect(state.attentionItems(), hasLength(1));
    });

    test('lists the oldest entry first and breaks ties by entry ID', () {
      final state = seeded()
        ..addEntry(uncategorizedExpense(entryThreeID, date: later))
        ..addEntry(uncategorizedExpense(entryTwoID, date: earlier))
        ..addEntry(uncategorizedExpense(entryOneID, date: earlier));

      final ids = [
        for (final item in state.attentionItems())
          (item as EntryWithoutCategory).entryID,
      ];

      expect(ids, [entryOneID, entryTwoID, entryThreeID]);
    });

    test('drops an item once its entry is given a category', () {
      final state = seeded()
        ..addEntry(uncategorizedExpense(entryOneID))
        ..updateEntry(
          entry(
            id: entryOneID,
            date: earlier,
            categoryID: expenseCategoryID,
            sourceID: accountID,
          ),
        );

      expect(state.attentionItems(), isEmpty);
    });

    test('ignores an entry in the bin and returns it on restore', () {
      final state = seeded()
        ..addEntry(uncategorizedExpense(entryOneID))
        ..archiveEntry(entryOneID);
      expect(state.attentionItems(), isEmpty);

      state.restoreEntry(entryOneID);
      expect(state.attentionItems(), hasLength(1));
    });

    test('ignores a transfer', () {
      final state = seeded()
        ..addEntry(
          entry(
            id: entryOneID,
            sourceID: accountID,
            destinationID: otherAccountID,
          ),
        );

      expect(state.attentionItems(), isEmpty);
    });

    test('ignores an opening balance', () {
      final state = seeded()
        ..setOpeningBalance(
          date: DateTime.utc(2026),
          Decimal.fromInt(100),
          accountID,
        );

      expect(state.attentionItems(), isEmpty);
    });

    test('ignores a system entry even when it counts in analysis', () {
      final state = replayed(
        Entry(
          date: DateTime.utc(2026),
          id: entryOneID,
          amount: Decimal.fromInt(5),
          name: 'Adjustment',
          sourceID: accountID,
          systemKind: SystemEntryKind.balanceAdjustment,
        ),
      );

      expect(state.attentionItems(), isEmpty);
    });

    test('ignores an entry excluded from analysis', () {
      final state = seeded()
        ..addEntry(
          entry(id: entryOneID, sourceID: accountID, includeInAnalysis: false),
        );

      expect(state.attentionItems(), isEmpty);
    });

    test('ignores an entry whose category is excluded from analysis', () {
      final state = seeded()
        ..addCategory(category(excludedCategoryID, includeInAnalysis: false))
        ..addEntry(
          entry(
            id: entryOneID,
            categoryID: excludedCategoryID,
            sourceID: accountID,
          ),
        );

      expect(state.attentionItems(), isEmpty);
    });
  });

  group('EntryWithoutCategory', () {
    EntryWithoutCategory item({String name = 'e', DateTime? date}) =>
        EntryWithoutCategory(
          entryID: entryOneID,
          name: name,
          amount: Decimal.fromInt(-10),
          date: date ?? earlier,
        );

    test('equals an item with the same fields and shares its hash', () {
      expect(item(), item());
      expect(item().hashCode, item().hashCode);
    });

    test('differs when a field differs', () {
      expect(item(), isNot(item(name: 'other')));
      expect(item(), isNot(item(date: later)));
    });

    test('describes itself', () {
      expect(item().toString(), startsWith('EntryWithoutCategory('));
    });
  });
}
