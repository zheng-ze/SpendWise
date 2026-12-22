import 'package:domain/domain.dart';
import 'package:test/test.dart';

const accountA = '11111111-1111-4111-8111-111111111111';
const accountB = '11111111-1111-4111-8111-111111111112';
const pocketP = '22222222-2222-4222-8222-222222222221';
const pocketQ = '22222222-2222-4222-8222-222222222222';
const categoryC = '33333333-3333-4333-8333-333333333331';
const categoryD = '33333333-3333-4333-8333-333333333332';
const categoryE = '33333333-3333-4333-8333-333333333333';
const categoryF = '33333333-3333-4333-8333-333333333334';
const ghostID = '99999999-9999-4999-8999-999999999999';

Account account(
  String id, {
  String name = 'acc',
  Set<String> subPocketIDs = const {},
  LifecycleState lifecycle = LifecycleState.active,
}) => Account(
  id: id,
  name: name,
  type: AccountType.savings,
  subPocketIDs: subPocketIDs,
  lifecycle: lifecycle,
);

SubPocket pocket(
  String id, {
  String name = 'pkt',
  LifecycleState lifecycle = LifecycleState.active,
}) => SubPocket(id: id, name: name, lifecycle: lifecycle);

TransactionCategory category(
  String id, {
  String name = 'cat',
  CategoryKind kind = CategoryKind.expense,
  String? parentID,
  LifecycleState lifecycle = LifecycleState.active,
}) => TransactionCategory(
  id: id,
  name: name,
  kind: kind,
  colorHex: '#888888',
  includeInAnalysis: true,
  parentID: parentID,
  symbol: 'tag',
  lifecycle: lifecycle,
);

Entry entry({
  required String sourceID,
  String? destinationID,
  String? categoryID,
}) => Entry(
  date: DateTime.utc(2026),
  amount: Decimal.fromInt(-10),
  name: 'e',
  sourceID: sourceID,
  destinationID: destinationID,
  categoryID: categoryID,
);

void main() {
  test('a ledger built with no arguments is empty', () {
    final ledger = LedgerState();
    expect(ledger.moneySources, isEmpty);
    expect(ledger.entries, isEmpty);
    expect(ledger.categories, isEmpty);
  });

  group('active and binned sets', () {
    final ledger = LedgerState()
      ..addAccount(account(accountA))
      ..addAccount(account(accountB))
      ..addAccount(account(ghostID, name: 'pocket parent'))
      ..addPocket(pocket(pocketP), ghostID)
      ..addEntry(entry(sourceID: pocketP))
      ..addCategory(category(categoryC))
      ..addCategory(category(categoryD))
      ..deleteAccount(ghostID)
      ..purgeAccount(ghostID)
      ..deleteAccount(accountB)
      ..deleteCategory(categoryD);

    test('active sets hold only active ids', () {
      expect(ledger.activeSources, {accountA});
      expect(ledger.activeCategories, {categoryC});
    });

    test('binned sets hold only archived ids', () {
      expect(ledger.binnedSources, {accountB});
      expect(ledger.binnedCategories, {categoryD});
    });
  });

  group('activeAccounts', () {
    test('name-sorted ascending, archived absent, pockets absent', () {
      final ledger = LedgerState()
        ..addAccount(account(accountA, name: 'zulu'))
        ..addAccount(account(accountB, name: 'alpha'))
        ..addAccount(account(ghostID, name: 'archived'))
        ..addPocket(pocket(pocketP, name: 'aaa'), accountA)
        ..deleteAccount(ghostID);

      expect(ledger.activeAccounts.map((a) => a.name), ['alpha', 'zulu']);
    });
  });

  group('activePockets', () {
    test('resolves through the parent links, active only, name-sorted', () {
      final ledger = LedgerState()
        ..addAccount(account(accountA))
        ..addPocket(pocket(pocketP, name: 'zulu'), accountA)
        ..addPocket(pocket(pocketQ, name: 'alpha'), accountA)
        ..addPocket(pocket(ghostID, name: 'archived'), accountA)
        ..deletePocket(ghostID);

      final parent = ledger.moneySources[accountA]!.asAccount!;
      expect(ledger.activePockets(parent).map((p) => p.name), [
        'alpha',
        'zulu',
      ]);
    });

    test("another account's pockets are excluded", () {
      final ledger = LedgerState()
        ..addAccount(account(accountA))
        ..addAccount(account(accountB))
        ..addPocket(pocket(pocketP, name: 'mine'), accountA)
        ..addPocket(pocket(pocketQ, name: 'theirs'), accountB);

      final owner = ledger.moneySources[accountA]!.asAccount!;
      expect(ledger.activePockets(owner).map((p) => p.name), ['mine']);
    });
  });

  group('owningAccount', () {
    test('a pocket yields the account holding its id', () {
      final ledger = LedgerState()
        ..addAccount(account(accountA, name: 'Bank'))
        ..addAccount(account(accountB, name: 'Other'))
        ..addPocket(pocket(pocketP), accountA)
        ..addPocket(pocket(pocketQ), accountB);

      expect(ledger.owningAccount(pocketP)?.name, 'Bank');
      expect(ledger.owningAccount(pocketQ)?.name, 'Other');
    });

    test('an account has no parent', () {
      final ledger = LedgerState()
        ..addAccount(account(accountA))
        ..addPocket(pocket(pocketP), accountA);

      expect(ledger.owningAccount(accountA), isNull);
    });

    test('an unknown id yields null', () {
      final ledger = LedgerState()..addAccount(account(accountA));

      expect(ledger.owningAccount(ghostID), isNull);
    });

    test('an archived pocket still resolves its parent', () {
      final ledger = LedgerState()
        ..addAccount(account(accountA, name: 'Bank'))
        ..addPocket(pocket(pocketP), accountA)
        ..deletePocket(pocketP);

      expect(ledger.owningAccount(pocketP)?.id, accountA);
    });

    test('a referenced pocket keeps its parent across a purge', () {
      final ledger = LedgerState()
        ..addAccount(account(ghostID, name: 'pocket parent'))
        ..addPocket(pocket(pocketP), ghostID)
        ..addEntry(entry(sourceID: pocketP))
        ..deleteAccount(ghostID)
        ..purgeAccount(ghostID);

      expect(ledger.owningAccount(pocketP)?.id, ghostID);
    });

    test('a pocket purged away with its parent yields null', () {
      final ledger = LedgerState()
        ..addAccount(account(ghostID, name: 'pocket parent'))
        ..addPocket(pocket(pocketP), ghostID)
        ..deleteAccount(ghostID)
        ..purgeAccount(ghostID);

      expect(ledger.moneySources[pocketP], isNull);
      expect(ledger.owningAccount(pocketP), isNull);
    });
  });

  group('sourceName', () {
    test('an account yields its own name', () {
      final ledger = LedgerState()..addAccount(account(accountA, name: 'Bank'));

      expect(ledger.sourceName(accountA), 'Bank');
    });

    test('an owned pocket is parent-qualified', () {
      final ledger = LedgerState()
        ..addAccount(account(accountA, name: 'Bank'))
        ..addPocket(pocket(pocketP, name: 'Rent'), accountA);

      expect(ledger.sourceName(pocketP), 'Bank/Rent');
    });

    test('a null or unknown id yields null', () {
      final ledger = LedgerState()..addAccount(account(accountA));

      expect(ledger.sourceName(null), isNull);
      expect(ledger.sourceName(ghostID), isNull);
    });

    test('an archived holder still resolves its name', () {
      final ledger = LedgerState()
        ..addAccount(account(accountA, name: 'Bank'))
        ..deleteAccount(accountA);

      expect(ledger.sourceName(accountA), 'Bank');
    });
  });

  group('reference counts', () {
    final ledger = LedgerState()
      ..addAccount(account(accountA))
      ..addAccount(account(accountB))
      ..addPocket(pocket(pocketP), accountB)
      ..addCategory(category(categoryC))
      ..addCategory(category(categoryD))
      ..addEntry(entry(sourceID: accountA, categoryID: categoryC))
      ..addEntry(entry(sourceID: accountB, destinationID: accountA))
      ..addEntry(entry(sourceID: pocketP, categoryID: categoryD));

    test('entriesReferencing spans source and destination', () {
      expect(ledger.entriesReferencing(accountA), 2);
      expect(ledger.entriesReferencing(pocketP), 1);
      expect(ledger.entriesReferencing(ghostID), 0);
    });

    test('entryCount counts an entry touching two ids in the set once', () {
      expect(ledger.entryCount({accountA, accountB}), 2);
      expect(ledger.entryCount({accountA}), 2);
      expect(ledger.entryCount({}), 0);
    });

    test('entryCountReferencing counts entries carrying the category', () {
      expect(ledger.entryCountReferencing(categoryC), 1);
      expect(ledger.entryCountReferencing(ghostID), 0);
    });
  });

  group('categoriesGroupedByParent', () {
    test('roots sorted by name, each root followed by its own children '
        'sorted by name, archived rows excluded', () {
      final ledger = LedgerState()
        ..addCategory(category(categoryD, name: 'Zeta'))
        ..addCategory(category(categoryC, name: 'Alpha'))
        ..addCategory(category(categoryE, name: 'Zulu', parentID: categoryD))
        ..addCategory(category(categoryF, name: 'Ants', parentID: categoryD))
        ..addCategory(category(accountA, name: 'Bees', parentID: categoryC))
        ..addCategory(category(accountB, name: 'GoneRoot'))
        ..deleteCategory(accountB)
        ..addCategory(category(pocketP, name: 'GoneChild', parentID: categoryC))
        ..deleteCategory(pocketP);

      expect(
        ledger
            .categoriesGroupedByParent(CategoryKind.expense)
            .map((c) => c.name),
        ['Alpha', 'Bees', 'Zeta', 'Ants', 'Zulu'],
      );
    });

    test('a different kind is excluded entirely', () {
      final ledger = LedgerState()
        ..addCategory(category(categoryC, name: 'Food'))
        ..addCategory(
          category(categoryD, name: 'Salary', kind: CategoryKind.income),
        );

      expect(
        ledger
            .categoriesGroupedByParent(CategoryKind.expense)
            .map((c) => c.name),
        ['Food'],
      );
      expect(
        ledger
            .categoriesGroupedByParent(CategoryKind.income)
            .map((c) => c.name),
        ['Salary'],
      );
    });
  });
}
