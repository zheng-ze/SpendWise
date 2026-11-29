import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _day = DateTime.utc(2026, 3, 1);

BlockedPlan _plan({
  String planID = 'plan-a',
  DateTime? firstMissed,
  int missedCount = 2,
  PlanBlockCause cause = PlanBlockCause.categoryInBin,
  String? referenceID = 'ref-a',
  String? restoreID = 'restore-a',
}) => BlockedPlan(
  planID: planID,
  firstMissed: firstMissed ?? _day,
  missedCount: missedCount,
  cause: cause,
  referenceID: referenceID,
  restoreID: restoreID,
);

void main() {
  group('BlockedPlan equality', () {
    test('equal when every field matches, with equal hash codes', () {
      expect(_plan(), _plan());
      expect(_plan().hashCode, _plan().hashCode);
    });

    test('is not equal to a different type', () {
      expect(_plan() == Object(), isFalse);
    });

    final differing = <String, BlockedPlan>{
      'planID': _plan(planID: 'plan-b'),
      'firstMissed': _plan(firstMissed: DateTime.utc(2026, 3, 2)),
      'missedCount': _plan(missedCount: 3),
      'cause': _plan(cause: PlanBlockCause.zeroAmount),
      'referenceID': _plan(referenceID: null),
      'restoreID': _plan(restoreID: null),
    };

    for (final entry in differing.entries) {
      test('differs when ${entry.key} differs', () {
        expect(_plan() == entry.value, isFalse);
      });
    }
  });

  test('toString lists every field', () {
    expect(
      _plan().toString(),
      'BlockedPlan(plan-a, $_day, 2, PlanBlockCause.categoryInBin, ref-a, restore-a)',
    );
  });
}
