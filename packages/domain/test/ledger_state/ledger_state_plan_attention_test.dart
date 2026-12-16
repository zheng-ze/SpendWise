import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  String uuid(int n) =>
      '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

  final accountID = uuid(1);
  final otherAccountID = uuid(2);
  final pocketID = uuid(3);
  final expenseCategoryID = uuid(4);
  final incomeCategoryID = uuid(5);
  final planID = uuid(6);
  final parentCategoryID = uuid(7);
  final childCategoryID = uuid(8);
  const lettersPlanID = 'abcdef00-0000-4000-8000-0000000000a1';

  final feb15 = DateTime.utc(2026, 2, 15);
  final mar15 = DateTime.utc(2026, 3, 15);
  final apr15 = DateTime.utc(2026, 4, 15);
  final feb20 = DateTime.utc(2026, 2, 20);
  final apr20 = DateTime.utc(2026, 4, 20);

  TransactionCategory category(
    String id, {
    CategoryKind kind = CategoryKind.expense,
    String? parentID,
    LifecycleState lifecycle = LifecycleState.active,
  }) => TransactionCategory(
    id: id,
    name: 'Category',
    kind: kind,
    colorHex: '#888888',
    includeInAnalysis: true,
    parentID: parentID,
    symbol: 'tag',
    lifecycle: lifecycle,
  );

  LedgerState seeded() {
    final state = LedgerState();
    state.addAccount(
      Account(id: accountID, name: 'Checking', type: AccountType.cash),
    );
    state.addAccount(
      Account(id: otherAccountID, name: 'Savings', type: AccountType.savings),
    );
    state.addPocket(SubPocket(id: pocketID, name: 'Bills'), accountID);
    state.addCategory(category(expenseCategoryID));
    state.addCategory(category(incomeCategoryID, kind: CategoryKind.income));
    return state;
  }

  EntryTemplate template({
    Decimal? amount,
    String? sourceID,
    String? destinationID,
    String? categoryID,
  }) => EntryTemplate(
    amount: amount ?? Decimal.fromInt(-25),
    name: 'rent',
    sourceID: sourceID ?? accountID,
    destinationID: destinationID,
    categoryID: categoryID,
  );

  RecurringPlan plan({
    String? id,
    EntryTemplate? entryTemplate,
    DateTime? endDate,
    DateTime? lastResolvedDate,
  }) => RecurringPlan(
    id: id ?? planID,
    template: entryTemplate ?? template(categoryID: expenseCategoryID),
    frequency: RecurrenceFrequency.monthly,
    anchor: DateTime.utc(2026, 1, 15),
    endDate: endDate,
    lastResolvedDate: lastResolvedDate ?? DateTime.utc(2026, 1, 15),
  );

  Map<String, MoneySource> accountOnly() => {
    accountID: AccountSource(
      Account(id: accountID, name: 'Checking', type: AccountType.cash),
    ),
  };

  MoneySource accountSource(
    LifecycleState lifecycle, {
    Set<String> subPocketIDs = const {},
  }) => AccountSource(
    Account(
      id: accountID,
      name: 'Checking',
      type: AccountType.cash,
      subPocketIDs: subPocketIDs,
      lifecycle: lifecycle,
    ),
  );

  MoneySource pocketSource(LifecycleState lifecycle) => PocketSource(
    SubPocket(id: pocketID, name: 'Bills', lifecycle: lifecycle),
  );

  Map<String, TransactionCategory> categoriesWith(
    String id,
    CategoryKind kind,
    LifecycleState lifecycle,
  ) => {id: category(id, kind: kind, lifecycle: lifecycle)};

  LedgerState rawState({
    Map<String, MoneySource>? moneySources,
    Map<String, TransactionCategory>? categories,
    Map<String, Entry>? entries,
    Map<String, Entry>? binnedEntries,
    RecurringPlan? storedPlan,
  }) {
    final stored = storedPlan ?? plan();
    return LedgerState(
      moneySources: moneySources ?? accountOnly(),
      categories:
          categories ??
          {
            expenseCategoryID: category(
              expenseCategoryID,
              lifecycle: LifecycleState.archived,
            ),
          },
      entries: entries,
      binnedEntries: binnedEntries,
      plans: {stored.id: stored},
    );
  }

  Entry recorded(DateTime date, {String? forPlanID}) =>
      template().makeEntry(forPlanID ?? planID, date);

  Map<String, Entry> entriesOn(List<DateTime> dates, {String? forPlanID}) {
    final made = [for (final d in dates) recorded(d, forPlanID: forPlanID)];
    return {for (final e in made) e.id: e};
  }

  BlockedPlan blocked({
    required PlanBlockCause cause,
    String? referenceID,
    String? restoreID,
    DateTime? firstMissed,
    int missedCount = 1,
    String? blockedPlanID,
  }) => BlockedPlan(
    planID: blockedPlanID ?? planID,
    firstMissed: firstMissed ?? feb15,
    missedCount: missedCount,
    cause: cause,
    referenceID: referenceID,
    restoreID: restoreID,
  );

  group('plans that are not blocked', () {
    test('a plan with nothing due', () {
      final state = seeded()..addPlan(plan());
      state.deleteCategory(expenseCategoryID);

      expect(state.blockedPlans(today: DateTime.utc(2026, 2, 10)), isEmpty);
    });

    test('a due plan whose references are valid but not yet swept', () {
      final state = seeded()..addPlan(plan());

      expect(state.blockedPlans(today: apr20), isEmpty);
    });

    test('dates already recorded as entries', () {
      final state = rawState(entries: entriesOn([feb15, mar15]));

      expect(state.blockedPlans(today: mar15), isEmpty);
    });

    test('a date recorded in binned entries', () {
      final state = rawState(binnedEntries: entriesOn([feb15]));

      expect(state.blockedPlans(today: feb20), isEmpty);
    });

    test('dates after the end date are ignored', () {
      final ended = plan(endDate: DateTime.utc(2026, 2, 1));
      final state = rawState(storedPlan: ended);

      expect(state.blockedPlans(today: apr20), isEmpty);
    });
  });

  group('category in the bin', () {
    test('restores the category itself', () {
      final state = seeded()..addPlan(plan());
      state.deleteCategory(expenseCategoryID);

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.categoryInBin,
          referenceID: expenseCategoryID,
          restoreID: expenseCategoryID,
        ),
      ]);
    });

    test('restores the archived parent instead of the child', () {
      final state = seeded();
      state.addCategory(category(parentCategoryID));
      state.addCategory(category(childCategoryID, parentID: parentCategoryID));
      state.addPlan(plan(entryTemplate: template(categoryID: childCategoryID)));
      state.deleteCategory(parentCategoryID);

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.categoryInBin,
          referenceID: childCategoryID,
          restoreID: parentCategoryID,
        ),
      ]);
    });
  });

  group('pocket in the bin', () {
    test('as the source restores the pocket', () {
      final state = seeded();
      state.addPlan(plan(entryTemplate: template(sourceID: pocketID)));
      state.deletePocket(pocketID);

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.holderInBin,
          referenceID: pocketID,
          restoreID: pocketID,
        ),
      ]);
    });

    test('as the transfer destination restores the pocket', () {
      final state = seeded();
      final transferTemplate = template(
        amount: Decimal.fromInt(25),
        destinationID: pocketID,
      );
      state.addPlan(plan(entryTemplate: transferTemplate));
      state.deletePocket(pocketID);

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.holderInBin,
          referenceID: pocketID,
          restoreID: pocketID,
        ),
      ]);
    });

    test('with an archived owning account restores the account', () {
      final sources = {
        accountID: accountSource(
          LifecycleState.archived,
          subPocketIDs: {pocketID},
        ),
        pocketID: pocketSource(LifecycleState.archived),
      };
      final pocketPlan = plan(entryTemplate: template(sourceID: pocketID));
      final state = rawState(moneySources: sources, storedPlan: pocketPlan);

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.holderInBin,
          referenceID: pocketID,
          restoreID: accountID,
        ),
      ]);
    });

    test('an archived account without an owner restores itself', () {
      final sources = {accountID: accountSource(LifecycleState.archived)};
      final state = rawState(moneySources: sources);

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.holderInBin,
          referenceID: accountID,
          restoreID: accountID,
        ),
      ]);
    });
  });

  group('causes production cannot produce today', () {
    test('a purged category is unavailable', () {
      final categories = categoriesWith(
        expenseCategoryID,
        CategoryKind.expense,
        LifecycleState.referenceOnly,
      );
      final state = rawState(categories: categories);

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.categoryUnavailable,
          referenceID: expenseCategoryID,
        ),
      ]);
    });

    test('an unknown category is unavailable', () {
      final state = rawState(categories: {});

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.categoryUnavailable,
          referenceID: expenseCategoryID,
        ),
      ]);
    });

    test('a category of the wrong kind is a mismatch', () {
      final categories = categoriesWith(
        incomeCategoryID,
        CategoryKind.income,
        LifecycleState.active,
      );
      final incomePlan = plan(
        entryTemplate: template(categoryID: incomeCategoryID),
      );
      final state = rawState(categories: categories, storedPlan: incomePlan);

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.categoryKindMismatch,
          referenceID: incomeCategoryID,
        ),
      ]);
    });

    test('a purged holder is unavailable', () {
      final sources = {accountID: accountSource(LifecycleState.referenceOnly)};
      final state = rawState(moneySources: sources);

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.holderUnavailable,
          referenceID: accountID,
        ),
      ]);
    });

    test('an unknown holder is unavailable', () {
      final state = rawState(moneySources: {});

      expect(state.blockedPlans(today: feb20), [
        blocked(
          cause: PlanBlockCause.holderUnavailable,
          referenceID: accountID,
        ),
      ]);
    });

    test('a zero amount has no reference', () {
      final zeroPlan = plan(entryTemplate: template(amount: Decimal.zero));
      final state = rawState(storedPlan: zeroPlan);

      expect(state.blockedPlans(today: feb20), [
        blocked(cause: PlanBlockCause.zeroAmount),
      ]);
    });
  });

  group('counting', () {
    LedgerState binnedCategoryState({Map<String, Entry>? entries}) {
      final state = seeded()..addPlan(plan());
      state.deleteCategory(expenseCategoryID);
      return entries == null
          ? state
          : LedgerState(
              moneySources: state.moneySources,
              categories: state.categories,
              plans: state.plans,
              entries: entries,
            );
    }

    test('reports the earliest date and the number of missed dates', () {
      final state = binnedCategoryState();

      expect(state.blockedPlans(today: apr20), [
        blocked(
          cause: PlanBlockCause.categoryInBin,
          referenceID: expenseCategoryID,
          restoreID: expenseCategoryID,
          missedCount: 3,
        ),
      ]);
    });

    test('counts only unrecorded dates when other dates are recorded', () {
      final state = binnedCategoryState(entries: entriesOn([feb15, apr15]));

      expect(state.blockedPlans(today: apr20), [
        blocked(
          cause: PlanBlockCause.categoryInBin,
          referenceID: expenseCategoryID,
          restoreID: expenseCategoryID,
          firstMissed: mar15,
        ),
      ]);
    });

    test('lists blocked plans in id order', () {
      final state = seeded();
      state.addPlan(plan(id: uuid(9)));
      state.addPlan(plan(id: lettersPlanID));
      state.addPlan(plan(id: uuid(10)));
      state.deleteCategory(expenseCategoryID);

      final ids = state.blockedPlans(today: feb20).map((p) => p.planID);

      expect(ids, [uuid(9), uuid(10), lettersPlanID]..sort());
    });
  });

  group('today', () {
    test('is normalized to its calendar day, matching ids with letters', () {
      final entries = entriesOn([feb15], forPlanID: lettersPlanID);
      final state = rawState(
        storedPlan: plan(id: lettersPlanID),
        entries: entries,
      );

      final result = state.blockedPlans(
        today: DateTime.utc(2026, 3, 15, 0, 30),
      );

      expect(result.single.planID, lettersPlanID);
      expect(result.single.firstMissed, mar15);
      expect(result.single.missedCount, 1);
    });
  });

  group('purity', () {
    test('does not mutate the state', () {
      final state = seeded()..addPlan(plan());
      state.deleteCategory(expenseCategoryID);
      final plansBefore = Map.of(state.plans);
      final categoriesBefore = Map.of(state.categories);

      state.blockedPlans(today: apr20);

      expect(state.plans, plansBefore);
      expect(state.categories, categoriesBefore);
      expect(state.entries, isEmpty);
    });
  });

  group('parity with resolvePlans failures', () {
    test('groups the same earliest date and count per plan', () {
      final state = seeded();
      state.addCategory(category(parentCategoryID));
      final pocketTemplate = template(sourceID: pocketID);
      final parentTemplate = template(categoryID: parentCategoryID);
      state.addPlan(plan(id: uuid(11)));
      state.addPlan(plan(id: uuid(12), entryTemplate: pocketTemplate));
      state.addPlan(plan(id: uuid(13), entryTemplate: parentTemplate));
      state.resolvePlans(feb20);
      state.updatePlan(plan(id: uuid(11)));
      state.deleteCategory(expenseCategoryID);
      state.deletePocket(pocketID);

      final actual = state
          .blockedPlans(today: apr20)
          .map((p) => (p.planID, p.firstMissed, p.missedCount))
          .toList();
      final failures = state.resolvePlans(apr20).failures;
      final expected = <(String, DateTime, int)>[];
      for (final id in failures.map((f) => f.planID).toSet()) {
        final dates = failures
            .where((f) => f.planID == id)
            .map((f) => f.occurrence)
            .toList();
        expected.add((id, dates.first, dates.length));
      }

      expect(actual, isNotEmpty);
      expect(actual, expected);
    });
  });
}
