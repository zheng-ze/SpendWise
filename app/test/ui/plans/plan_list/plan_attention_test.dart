import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ui/plans/plan_list/plan_attention.dart';

void main() {
  String uuid(int n) =>
      '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

  final accountID = uuid(1);
  final otherAccountID = uuid(2);
  final pocketID = uuid(3);
  final categoryID = uuid(4);
  final parentCategoryID = uuid(5);
  final planID = uuid(6);
  final otherPlanID = uuid(7);

  final oct1 = DateTime.utc(2026, 10, 1);
  final oct5 = DateTime.utc(2026, 10, 5);

  TransactionCategory category(String id, String name, {String? parentID}) =>
      TransactionCategory(
        id: id,
        name: name,
        kind: CategoryKind.expense,
        colorHex: '#888888',
        includeInAnalysis: true,
        parentID: parentID,
        symbol: 'tag',
      );

  MoneySource account(String id, String name, {Set<String>? pockets}) =>
      AccountSource(
        Account(
          id: id,
          name: name,
          type: AccountType.cash,
          subPocketIDs: pockets ?? {},
        ),
      );

  RecurringPlan plan(
    String id,
    String name, {
    String? destinationID,
    String? sourceID,
  }) => RecurringPlan(
    id: id,
    template: EntryTemplate(
      amount: Decimal.fromInt(-10),
      name: name,
      sourceID: sourceID ?? accountID,
      destinationID: destinationID,
    ),
    frequency: RecurrenceFrequency.monthly,
    anchor: oct1,
    lastResolvedDate: DateTime.utc(2026, 9, 30),
  );

  LedgerState stateWith({
    List<RecurringPlan>? plans,
    List<TransactionCategory>? categories,
    Map<String, MoneySource>? sources,
  }) => LedgerState(
    moneySources:
        sources ??
        {
          accountID: account(accountID, 'Checking', pockets: {pocketID}),
          otherAccountID: account(otherAccountID, 'Savings'),
          pocketID: PocketSource(SubPocket(id: pocketID, name: 'Bills')),
        },
    categories: {
      for (final c in categories ?? <TransactionCategory>[]) c.id: c,
    },
    plans: {
      for (final p in plans ?? [plan(planID, 'Gym membership')]) p.id: p,
    },
  );

  BlockedPlan blocked({
    String? id,
    PlanBlockCause cause = PlanBlockCause.categoryInBin,
    DateTime? firstMissed,
    int missedCount = 1,
    String? referenceID,
    String? restoreID,
  }) => BlockedPlan(
    planID: id ?? planID,
    firstMissed: firstMissed ?? oct1,
    missedCount: missedCount,
    cause: cause,
    referenceID: referenceID,
    restoreID: restoreID,
  );

  PlanAttentionNotice single(LedgerState state, BlockedPlan item) =>
      planAttentionNotices(state, [item]).single;

  group('title', () {
    final state = stateWith();

    test('names one missed date', () {
      final notice = single(state, blocked());

      expect(notice.title, 'Gym membership missed 1 October');
    });

    test('adds "1 more date" for two missed dates', () {
      final notice = single(state, blocked(missedCount: 2));

      expect(notice.title, 'Gym membership missed 1 October and 1 more date');
    });

    test('counts the further dates for several missed dates', () {
      final notice = single(state, blocked(missedCount: 4));

      expect(notice.title, 'Gym membership missed 1 October and 3 more dates');
    });
  });

  group('category causes', () {
    final fitness = category(categoryID, 'Fitness');

    test('in the bin names the category and offers restore then change', () {
      final state = stateWith(categories: [fitness]);
      final notice = single(
        state,
        blocked(referenceID: categoryID, restoreID: categoryID),
      );

      expect(notice.reason, 'Its category, Fitness, is in the recycle bin.');
      expect(notice.primaryAction, PlanAttentionAction.restore);
      expect(notice.primaryLabel, 'Restore Fitness');
      expect(notice.secondaryAction, PlanAttentionAction.changeCategory);
      expect(notice.secondaryLabel, 'Change category');
    });

    test('in the bin under a binned parent labels restore with the parent', () {
      final state = stateWith(
        categories: [fitness, category(parentCategoryID, 'Health')],
      );
      final notice = single(
        state,
        blocked(referenceID: categoryID, restoreID: parentCategoryID),
      );

      expect(notice.reason, 'Its category, Fitness, is in the recycle bin.');
      expect(notice.primaryLabel, 'Restore Health');
    });

    test('unavailable offers only change category', () {
      final state = stateWith(categories: [fitness]);
      final notice = single(
        state,
        blocked(
          cause: PlanBlockCause.categoryUnavailable,
          referenceID: categoryID,
        ),
      );

      expect(notice.reason, 'Its category, Fitness, was permanently deleted.');
      expect(notice.primaryAction, PlanAttentionAction.changeCategory);
      expect(notice.primaryLabel, 'Change category');
      expect(notice.secondaryAction, isNull);
      expect(notice.secondaryLabel, isNull);
    });

    test('unavailable without a name drops the name', () {
      final notice = single(
        stateWith(),
        blocked(
          cause: PlanBlockCause.categoryUnavailable,
          referenceID: categoryID,
        ),
      );

      expect(notice.reason, 'Its category was permanently deleted.');
    });

    test('kind mismatch offers only change category', () {
      final state = stateWith(categories: [fitness]);
      final notice = single(
        state,
        blocked(
          cause: PlanBlockCause.categoryKindMismatch,
          referenceID: categoryID,
        ),
      );

      expect(notice.reason, "Its category, Fitness, doesn't match this plan.");
      expect(notice.primaryAction, PlanAttentionAction.changeCategory);
      expect(notice.secondaryAction, isNull);
    });
  });

  group('holder causes', () {
    test('source in the bin offers restore of the holder only', () {
      final notice = single(
        stateWith(),
        blocked(
          cause: PlanBlockCause.holderInBin,
          referenceID: pocketID,
          restoreID: pocketID,
        ),
      );

      expect(
        notice.reason,
        'Its account, Checking/Bills, is in the recycle bin.',
      );
      expect(notice.primaryAction, PlanAttentionAction.restore);
      expect(notice.primaryLabel, 'Restore Checking/Bills');
      expect(notice.secondaryAction, isNull);
    });

    test('destination in the bin says the account it transfers to', () {
      final state = stateWith(
        plans: [plan(planID, 'Gym membership', destinationID: otherAccountID)],
      );
      final notice = single(
        state,
        blocked(
          cause: PlanBlockCause.holderInBin,
          referenceID: otherAccountID,
          restoreID: otherAccountID,
        ),
      );

      expect(
        notice.reason,
        'The account it transfers to, Savings, is in the recycle bin.',
      );
      expect(notice.primaryLabel, 'Restore Savings');
    });

    test('binned owning account labels restore with the account', () {
      final notice = single(
        stateWith(),
        blocked(
          cause: PlanBlockCause.holderInBin,
          referenceID: pocketID,
          restoreID: accountID,
        ),
      );

      expect(
        notice.reason,
        'Its account, Checking/Bills, is in the recycle bin.',
      );
      expect(notice.primaryLabel, 'Restore Checking');
    });

    test('unavailable source offers delete plan', () {
      final notice = single(
        stateWith(),
        blocked(
          cause: PlanBlockCause.holderUnavailable,
          referenceID: otherAccountID,
        ),
      );

      expect(notice.reason, 'Its account, Savings, was permanently deleted.');
      expect(notice.primaryAction, PlanAttentionAction.deletePlan);
      expect(notice.primaryLabel, 'Delete plan');
      expect(notice.secondaryAction, isNull);
    });

    test('unavailable source without a name drops the name', () {
      final missingID = uuid(90);
      final notice = single(
        stateWith(),
        blocked(
          cause: PlanBlockCause.holderUnavailable,
          referenceID: missingID,
        ),
      );

      expect(notice.reason, 'Its account was permanently deleted.');
    });

    test('unavailable destination names the account it transfers to', () {
      final state = stateWith(
        plans: [plan(planID, 'Gym membership', destinationID: otherAccountID)],
      );
      final notice = single(
        state,
        blocked(
          cause: PlanBlockCause.holderUnavailable,
          referenceID: otherAccountID,
        ),
      );

      expect(
        notice.reason,
        'The account it transfers to, Savings, was permanently deleted.',
      );
    });

    test('unavailable destination without a name drops the name', () {
      final missingID = uuid(91);
      final state = stateWith(
        plans: [plan(planID, 'Gym membership', destinationID: missingID)],
      );
      final notice = single(
        state,
        blocked(
          cause: PlanBlockCause.holderUnavailable,
          referenceID: missingID,
        ),
      );

      expect(
        notice.reason,
        'The account it transfers to was permanently deleted.',
      );
    });
  });

  test('zero amount states the amount and offers delete plan', () {
    final notice = single(
      stateWith(),
      blocked(cause: PlanBlockCause.zeroAmount),
    );

    expect(notice.reason, 'Its amount is zero.');
    expect(notice.primaryAction, PlanAttentionAction.deletePlan);
    expect(notice.primaryLabel, 'Delete plan');
    expect(notice.secondaryAction, isNull);
  });

  group('ordering and filtering', () {
    test('sorts by first missed date, then plan name, then plan id', () {
      final state = stateWith(
        plans: [
          plan(uuid(10), 'Zeta'),
          plan(uuid(11), 'Alpha'),
          plan(uuid(12), 'Alpha'),
          plan(uuid(13), 'Early'),
        ],
      );
      final notices = planAttentionNotices(state, [
        blocked(id: uuid(10), cause: PlanBlockCause.zeroAmount),
        blocked(id: uuid(12), cause: PlanBlockCause.zeroAmount),
        blocked(id: uuid(11), cause: PlanBlockCause.zeroAmount),
        blocked(
          id: uuid(13),
          cause: PlanBlockCause.zeroAmount,
          firstMissed: oct5,
        ),
      ]);

      expect(notices.map((notice) => notice.planID), [
        uuid(11),
        uuid(12),
        uuid(10),
        uuid(13),
      ]);
    });

    test('a blocked plan missing from the state yields no notice', () {
      final notices = planAttentionNotices(stateWith(), [
        blocked(id: otherPlanID, cause: PlanBlockCause.zeroAmount),
      ]);

      expect(notices, isEmpty);
    });
  });
}
