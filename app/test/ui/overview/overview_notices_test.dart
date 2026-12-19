import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/persistence/store/ledger_store.dart';
import 'package:spendwise/ui/overview/overview_notices.dart';

import '../../support/enum_labels.dart';

void main() {
  String uuid(int n) =>
      '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

  final accountID = uuid(1);
  final planID = uuid(6);
  final otherPlanID = uuid(7);
  final oct5 = DateTime.utc(2026, 10, 5);

  RecurringPlan plan(String id, String name) => RecurringPlan(
    id: id,
    template: EntryTemplate(
      amount: Decimal.fromInt(-10),
      name: name,
      sourceID: accountID,
    ),
    frequency: RecurrenceFrequency.monthly,
    anchor: DateTime.utc(2026, 10, 1),
    lastResolvedDate: DateTime.utc(2026, 9, 30),
  );

  final state = LedgerState(
    plans: {
      planID: plan(planID, 'Gym membership'),
      otherPlanID: plan(otherPlanID, 'Rent'),
    },
  );

  BlockedPlan blocked(String id, DateTime firstMissed) => BlockedPlan(
    planID: id,
    firstMissed: firstMissed,
    missedCount: 1,
    cause: PlanBlockCause.zeroAmount,
  );

  final gym = blocked(planID, oct5);
  final rent = blocked(otherPlanID, DateTime.utc(2026, 10, 7));

  group('overviewSaveNotice', () {
    for (final saveState in [
      SaveBannerState.retrying,
      SaveBannerState.failedWillRetry,
    ]) {
      test(
        '${saveBannerLabel(saveState)} gives the notice with no actions',
        () {
          final notice = overviewSaveNotice(saveState)!;

          expect(notice.kind, OverviewNoticeKind.saveRetrying);
          expect(notice.title, "Couldn't save changes");
          expect(notice.body, 'Retrying.');
          expect(notice.primaryAction, isNull);
          expect(notice.primaryLabel, isNull);
          expect(notice.secondaryAction, isNull);
          expect(notice.secondaryLabel, isNull);
        },
      );
    }

    test('clear gives none', () {
      expect(overviewSaveNotice(SaveBannerState.clear), isNull);
    });
  });

  group('overviewPlanNotice', () {
    test('one plan names the plan and its first missed date', () {
      final notice = overviewPlanNotice(state, [gym])!;

      expect(notice.kind, OverviewNoticeKind.planAttention);
      expect(notice.title, 'A plan needs attention');
      expect(notice.body, 'Gym membership missed 5 October.');
    });

    test('two plans use the count form without a body', () {
      final notice = overviewPlanNotice(state, [gym, rent])!;

      expect(notice.title, '2 plans need attention');
      expect(notice.body, isNull);
    });

    test('nothing visible gives none', () {
      expect(overviewPlanNotice(state, const []), isNull);
    });

    test('Review and Dismiss carry their labels and actions', () {
      final notice = overviewPlanNotice(state, [gym])!;

      expect(notice.primaryLabel, 'Review');
      expect(notice.primaryAction, OverviewNoticeAction.reviewPlans);
      expect(notice.secondaryLabel, 'Dismiss');
      expect(notice.secondaryAction, OverviewNoticeAction.dismissPlans);
    });
  });

  group('overviewNotices', () {
    test('puts the save notice before the plan notice', () {
      final notices = overviewNotices(
        saveState: SaveBannerState.retrying,
        ledgerState: state,
        visiblePlans: [gym],
      );

      expect(notices.map((n) => n.kind), [
        OverviewNoticeKind.saveRetrying,
        OverviewNoticeKind.planAttention,
      ]);
    });

    test('returns only the notices that exist', () {
      final notices = overviewNotices(
        saveState: SaveBannerState.clear,
        ledgerState: state,
        visiblePlans: const [],
      );

      expect(notices, isEmpty);
    });
  });

  group('OverviewNotice', () {
    test('equal values are equal and share a hash code', () {
      final a = overviewPlanNotice(state, [gym])!;
      final b = overviewPlanNotice(state, [gym])!;

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('different values are not equal', () {
      final a = overviewPlanNotice(state, [gym])!;
      final b = overviewPlanNotice(state, [gym, rent])!;

      expect(a, isNot(b));
    });
  });

  group('planNoticeKey', () {
    test('pairs the plan id with its first missed date', () {
      final key = planNoticeKey(gym);

      expect(key, (planID: planID, firstMissed: oct5));
    });
  });
}
