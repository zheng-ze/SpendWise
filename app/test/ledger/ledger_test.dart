import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:test_support/test_support.dart';

SubPocket _pocket({String name = 'pocket'}) => SubPocket(name: name);

class _ExplodingPlan extends RecurringPlan {
  new({required super.template})
    : super(
        frequency: RecurrenceFrequency.monthly,
        anchor: DateTime.utc(2026, 1, 10),
        lastResolvedDate: DateTime.utc(2026, 1, 10),
      );

  @override
  List<DateTime> occurrences({
    required DateTime after,
    required DateTime upTo,
  }) => throw StateError('resolution failed');
}

RecurringPlan _plan({
  required EntryTemplate template,
  required DateTime anchor,
  required DateTime lastResolvedDate,
  String? id,
}) => RecurringPlan(
  id: id,
  template: template,
  frequency: RecurrenceFrequency.monthly,
  anchor: anchor,
  lastResolvedDate: lastResolvedDate,
);

List<List<LedgerChange>> _batchesOf(Ledger ledger) {
  final batches = <List<LedgerChange>>[];
  ledger.bus.subscribe().listen(batches.add);
  return batches;
}

void main() {
  test('mutationPublishesItsFacts', () {
    final ledger = Ledger();
    final batches = _batchesOf(ledger);

    final account = testAccount();
    ledger.commands.addAccount(account);

    expect(batches, [
      [UpsertAccount(account)],
    ]);
  });

  test('cascadeMutationPublishesAllFactsInOneBatch', () {
    final ledger = Ledger();
    final account = testAccount();
    ledger.commands.addAccount(account);
    final batches = _batchesOf(ledger);

    final pocket = _pocket();
    ledger.commands.addPocket(pocket, account.id);

    expect(batches, hasLength(1));
    expect(batches.single, [
      UpsertPocket(pocket),
      UpsertAccount(ledger.state.moneySources[account.id]!.asAccount!),
    ]);
  });

  test('updatePocketCommitsAndPublishesTheChangedPocket', () {
    final ledger = Ledger();
    final account = testAccount();
    ledger.commands.addAccount(account);
    final pocket = SubPocket(name: 'Bills');
    ledger.commands.addPocket(pocket, account.id);
    final updated = SubPocket(id: pocket.id, name: 'Rent');
    final batches = _batchesOf(ledger);

    final changes = ledger.commands.updatePocket(updated);

    expect(changes, [UpsertPocket(updated)]);
    expect(ledger.state.moneySources[pocket.id]?.name, 'Rent');
    expect(batches, [changes]);
  });

  test('rejectedMutationPublishesNothing', () {
    final ledger = Ledger();
    final batches = _batchesOf(ledger);
    var notifications = 0;
    ledger.addListener(() => notifications++);

    expect(
      () => ledger.commands.addEntry(
        testEntry(sourceID: '4f2c1b90-3e5d-4a18-9c7b-6d0e2a1f8b43'),
      ),
      throwsA(isA<UnknownHolder>()),
    );

    expect(batches, isEmpty);
    expect(notifications, 0);
    expect(ledger.state.entries, isEmpty);
  });

  test('rejectedBudgetMutationPublishesNothing', () {
    final ledger = Ledger();
    final batches = _batchesOf(ledger);
    var notifications = 0;
    ledger.addListener(() => notifications++);

    expect(
      () => ledger.commands.updateBudgetLimit(
        '4f2c1b90-3e5d-4a18-9c7b-6d0e2a1f8b43',
        Decimal.fromInt(10),
      ),
      throwsA(isA<UnknownBudget>()),
    );

    expect(batches, isEmpty);
    expect(notifications, 0);
    expect(ledger.state.budgets, isEmpty);
  });

  test('updateBudgetLimitReplacesLimitAndPublishesBudget', () {
    final ledger = Ledger();
    final batches = _batchesOf(ledger);

    final added = ledger.commands.addBudget(null, Decimal.fromInt(100));
    final budget = (added.single as UpsertBudget).budget;
    ledger.commands.updateBudgetLimit(budget.id, Decimal.fromInt(250));

    final updated = Budget(
      id: budget.id,
      categoryID: null,
      limit: Decimal.fromInt(250),
    );
    expect(batches, hasLength(2));
    expect(batches[1], [UpsertBudget(updated)]);
    expect(ledger.state.budgets[budget.id], updated);
  });

  test('sequentialMutationsPublishInOrder', () {
    final ledger = Ledger();
    final batches = _batchesOf(ledger);

    final first = testAccount(name: 'a');
    final second = testAccount(name: 'b');
    ledger.commands.addAccount(first);
    ledger.commands.addAccount(second);
    ledger.commands.addEntry(testEntry(sourceID: first.id, name: 'e'));

    expect(batches, hasLength(3));
    expect(batches[0], [UpsertAccount(first)]);
    expect(batches[1], [UpsertAccount(second)]);
    expect(batches[2].single, isA<UpsertEntry>());
  });

  test('mutationNotifiesListenersOncePerMutation', () {
    final ledger = Ledger();
    var notifications = 0;
    ledger.addListener(() => notifications++);

    final account = testAccount();
    ledger.commands.addAccount(account);
    ledger.commands.addPocket(_pocket(), account.id);

    expect(notifications, 2);
  });

  test('publishHappensBeforeListenersAreNotified', () {
    final ledger = Ledger();
    final order = <String>[];
    ledger.bus.subscribe().listen((_) => order.add('publish'));
    ledger.addListener(() => order.add('notify'));

    ledger.commands.addAccount(testAccount());

    expect(order, ['publish', 'notify']);
  });

  test('stateIsCommittedBeforeTheBatchIsPublished', () {
    final ledger = Ledger();
    final account = testAccount();
    final seen = <String?>[];
    ledger.bus.subscribe().listen(
      (_) => seen.add(ledger.state.moneySources[account.id]?.name),
    );

    ledger.commands.addAccount(account);

    expect(seen, [account.name]);
  });

  test('categoriesOfKindOrdersRootsThenTheirChildrenByName', () {
    final ledger = Ledger();
    final beta = testCategory(name: 'Beta');
    final alpha = testCategory(name: 'Alpha');
    ledger.commands.addCategory(beta);
    ledger.commands.addCategory(alpha);
    final betaZ = testCategory(name: 'Zeta', parentID: beta.id);
    final betaA = testCategory(name: 'Ants', parentID: beta.id);
    final alphaB = testCategory(name: 'Bees', parentID: alpha.id);
    ledger.commands.addCategory(betaZ);
    ledger.commands.addCategory(betaA);
    ledger.commands.addCategory(alphaB);

    expect(ledger.categories(CategoryKind.expense).map((c) => c.name), [
      'Alpha',
      'Bees',
      'Beta',
      'Ants',
      'Zeta',
    ]);
  });

  test('categoriesOfKindExcludesOtherKindsAndInactiveRows', () {
    final ledger = Ledger();
    final expense = testCategory(name: 'Food');
    final income = testCategory(name: 'Salary', kind: CategoryKind.income);
    final archived = testCategory(name: 'Gone');
    ledger.commands.addCategory(expense);
    ledger.commands.addCategory(income);
    ledger.commands.addCategory(archived);
    ledger.commands.deleteCategory(archived.id);

    expect(ledger.categories(CategoryKind.expense).map((c) => c.name), [
      'Food',
    ]);
    expect(ledger.categories(CategoryKind.income).map((c) => c.name), [
      'Salary',
    ]);
  });

  test('categoriesOfKindDropsAChildWhoseParentIsFilteredOut', () {
    final visible = testCategory(name: 'Visible');
    final parent = testCategory(name: 'Parent');
    final child = testCategory(name: 'Child', parentID: parent.id);
    final saved = LedgerState()
      ..apply([
        UpsertCategory(visible),
        UpsertCategory(parent.settingLifecycle(LifecycleState.archived)),
        UpsertCategory(child),
      ]);
    final ledger = Ledger(state: saved);

    expect(ledger.state.categories[child.id]!.lifecycle, LifecycleState.active);
    expect(ledger.categories(CategoryKind.expense).map((c) => c.name), [
      'Visible',
    ]);
  });

  test('categoriesOfKindSortsOrdinallyNotByLocale', () {
    final ledger = Ledger();
    for (final name in ['b', 'A', 'a', 'B']) {
      ledger.commands.addCategory(testCategory(name: name));
    }

    expect(ledger.categories(CategoryKind.expense).map((c) => c.name), [
      'A',
      'B',
      'a',
      'b',
    ]);
  });

  test('resolvePlansCommitsSuccessesAndDropsFailures', () {
    final ledger = Ledger();
    final account = testAccount();
    ledger.commands.addAccount(account);
    final category = testCategory(name: 'Rent');
    ledger.commands.addCategory(category);

    final anchor = DateTime.utc(2026, 1, 10);
    final healthy = _plan(
      template: EntryTemplate(
        amount: Decimal.fromInt(-100),
        name: 'healthy',
        sourceID: account.id,
      ),
      anchor: anchor,
      lastResolvedDate: anchor,
    );
    final doomed = _plan(
      template: EntryTemplate(
        amount: Decimal.fromInt(-50),
        name: 'doomed',
        sourceID: account.id,
        categoryID: category.id,
      ),
      anchor: anchor,
      lastResolvedDate: anchor,
    );
    ledger.commands.addPlan(healthy);
    ledger.commands.addPlan(doomed);

    ledger.commands.deleteCategory(category.id);

    final batches = _batchesOf(ledger);

    ledger.commands.resolvePlans(DateTime.utc(2026, 2, 15));

    final entries = ledger.state.entries.values.toList();
    expect(entries.map((e) => e.name), ['healthy']);
    expect(batches.single, contains(UpsertEntry(entries.single)));
  });

  test('stateIsAStableViewThatCannotBeDowncastToMutableState', () {
    final ledger = Ledger();
    final view = ledger.state;

    ledger.commands.addAccount(testAccount());

    expect(view, isNot(isA<LedgerState>()));
    expect(ledger.state, same(view));
    expect(view.moneySources, hasLength(1));
  });

  test('addPlanAndResolveCommitsPlanAndEntriesInOneBatch', () {
    final ledger = Ledger();
    final account = testAccount();
    ledger.commands.addAccount(account);
    final anchor = DateTime.utc(2026, 1, 10);
    final plan = _plan(
      template: EntryTemplate(
        amount: Decimal.fromInt(-100),
        name: 'rent',
        sourceID: account.id,
      ),
      anchor: anchor,
      lastResolvedDate: anchor,
    );
    final batches = _batchesOf(ledger);
    final revision = ledger.revision;

    ledger.commands.addPlanAndResolve(plan, DateTime.utc(2026, 2, 15));

    expect(ledger.state.plans, contains(plan.id));
    expect(ledger.state.entries.values.map((e) => e.name), ['rent']);
    expect(batches, hasLength(1));
    expect(ledger.revision, revision + 1);
  });

  test('rejectedAddPlanAndResolveStoresNothing', () {
    final ledger = Ledger();
    final anchor = DateTime.utc(2026, 1, 10);
    final plan = _plan(
      template: EntryTemplate(
        amount: Decimal.fromInt(-100),
        name: 'rent',
        sourceID: 'a0000000-0000-0000-0000-0000000000ff',
      ),
      anchor: anchor,
      lastResolvedDate: anchor,
    );

    expect(
      () => ledger.commands.addPlanAndResolve(plan, DateTime.utc(2026, 2, 15)),
      throwsA(isA<LedgerError>()),
    );

    expect(ledger.state.plans, isEmpty);
    expect(ledger.revision, 0);
  });

  test('addPlanAndResolveRestoresTheLedgerWhenResolutionThrows', () {
    final ledger = Ledger();
    final account = testAccount();
    ledger.commands.addAccount(account);
    final batches = _batchesOf(ledger);
    final revision = ledger.revision;
    final plan = _ExplodingPlan(
      template: EntryTemplate(
        amount: Decimal.fromInt(-100),
        name: 'rent',
        sourceID: account.id,
      ),
    );

    expect(
      () => ledger.commands.addPlanAndResolve(plan, DateTime.utc(2026, 2, 15)),
      throwsStateError,
    );

    expect(ledger.state.plans, isEmpty);
    expect(ledger.state.moneySources, contains(account.id));
    expect(ledger.revision, revision);
    expect(batches, isEmpty);
  });

  test('updatePlanAndResolveCommitsPlanAndEntriesInOneBatch', () {
    final ledger = Ledger();
    final account = testAccount();
    ledger.commands.addAccount(account);
    final anchor = DateTime.utc(2026, 1, 10);
    final template = EntryTemplate(
      amount: Decimal.fromInt(-100),
      name: 'rent',
      sourceID: account.id,
    );
    final plan = _plan(
      template: template,
      anchor: anchor,
      lastResolvedDate: anchor,
    );
    ledger.commands.addPlan(plan);
    final batches = _batchesOf(ledger);

    ledger.commands.updatePlanAndResolve(
      _plan(
        id: plan.id,
        template: template,
        anchor: anchor,
        lastResolvedDate: anchor,
      ),
      DateTime.utc(2026, 2, 15),
    );

    expect(ledger.state.entries.values.map((e) => e.name), ['rent']);
    expect(batches, hasLength(1));
  });

  test('entryLifecycleMutatorsPublishAndNotify', () {
    final ledger = Ledger();
    final account = testAccount();
    ledger.commands.addAccount(account);
    final entry = testEntry(sourceID: account.id);
    ledger.commands.addEntry(entry);
    var notifications = 0;
    ledger.addListener(() => notifications++);

    final archived = ledger.commands.archiveEntry(entry.id);
    final archivedEntry = ledger.state.binnedEntries[entry.id]!;
    expect(ledger.state.entries, isEmpty);
    expect(ledger.state.binnedEntries.keys, [entry.id]);

    final restored = ledger.commands.restoreEntry(entry.id);
    expect(ledger.state.entries.keys, [entry.id]);

    ledger.commands.archiveEntry(entry.id);
    final purged = ledger.commands.purgeEntry(entry.id);
    expect(purged, [DeleteEntry(entry.id)]);
    expect(ledger.state.binnedEntries, isEmpty);

    expect(archived, [UpsertEntry(archivedEntry)]);
    expect(restored, [UpsertEntry(entry)]);
    expect(notifications, 4);
    expect(ledger.commands.purgeEntry(entry.id), isEmpty);
    expect(notifications, 4);
  });
}
