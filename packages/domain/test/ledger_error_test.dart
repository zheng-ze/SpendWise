import 'package:domain/domain.dart';
import 'package:test/test.dart';

const _id = '11111111-1111-4111-8111-111111111111';
const _otherID = '22222222-2222-4222-8222-222222222222';

void main() {
  final identified = <String, LedgerError>{
    'idCollision': const IdCollision(_id),
    'unknownAccount': const UnknownAccount(_id),
    'unknownHolder': const UnknownHolder(_id),
    'unknownCategory': const UnknownCategory(_id),
    'unknownEntry': const UnknownEntry(_id),
    'unknownPlan': const UnknownPlan(_id),
    'exhaustedPlan': const ExhaustedPlan(_id),
    'unknownBudget': const UnknownBudget(_id),
    'inactiveReference': const InactiveReference(_id),
    'staleResolutionCursor': const StaleResolutionCursor(_id),
    'systemEntryLocked': const SystemEntryLocked(_id),
  };
  final plain = <String, LedgerError>{
    'zeroAmount': const ZeroAmount(),
    'categoryTooDeep': const CategoryTooDeep(),
    'categoryKindMismatch': const CategoryKindMismatch(),
    'categoryAlreadyBudgeted': const CategoryAlreadyBudgeted(),
  };

  group('identified errors', () {
    for (final entry in identified.entries) {
      test('${entry.key} names its case and id', () {
        expect(entry.value.toString(), 'LedgerError.${entry.key}($_id)');
      });
    }

    test('equal ids of the same case compare equal and share a hash code', () {
      expect(const IdCollision(_id), const IdCollision(_id));
      expect(const IdCollision(_id).hashCode, const IdCollision(_id).hashCode);
    });

    test('different ids or different cases never compare equal', () {
      expect(const IdCollision(_id), isNot(const IdCollision(_otherID)));
      expect(const IdCollision(_id), isNot(const UnknownAccount(_id)));
    });
  });

  group('plain errors', () {
    for (final entry in plain.entries) {
      test('${entry.key} names its case', () {
        expect(entry.value.toString(), 'LedgerError.${entry.key}');
      });
    }

    test('the same case compares equal and shares a hash code', () {
      expect(const ZeroAmount(), const ZeroAmount());
      expect(const ZeroAmount().hashCode, const ZeroAmount().hashCode);
    });

    test('different cases never compare equal', () {
      expect(const ZeroAmount(), isNot(const CategoryTooDeep()));
    });
  });
}
