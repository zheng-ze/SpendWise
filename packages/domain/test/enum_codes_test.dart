import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  group('SystemEntryKind', () {
    test('codes decode and unknown codes return null', () {
      expect(SystemEntryKind.openingBalance.code, 0);
      expect(SystemEntryKind.balanceAdjustment.code, 1);
      expect(SystemEntryKind.fromCode(0), SystemEntryKind.openingBalance);
      expect(SystemEntryKind.fromCode(1), SystemEntryKind.balanceAdjustment);
      expect(SystemEntryKind.fromCode(null), isNull);
      expect(SystemEntryKind.fromCode(-1), isNull);
    });
  });

  group('LifecycleState', () {
    test('codes never change, persistence writes them', () {
      const table = {
        0: LifecycleState.active,
        1: LifecycleState.archived,
        2: LifecycleState.referenceOnly,
        3: LifecycleState.tombstoned,
      };
      table.forEach((code, state) {
        expect(state.code, code);
        expect(LifecycleState.fromCode(code), state);
      });
    });

    test('fromCode rejects an unknown code', () {
      expect(() => LifecycleState.fromCode(-1), throwsA(isA<UnknownCode>()));
    });

    test('labels name each state for diagnostics', () {
      final labels = LifecycleState.values.map((state) => state.label);
      expect(labels, ['active', 'archived', 'referenceOnly', 'tombstoned']);
    });

    test('isActive is true only for active', () {
      for (final state in LifecycleState.values) {
        expect(state.isActive, state == LifecycleState.active);
      }
    });
  });

  group('AccountType', () {
    test('codes never change, persistence writes them', () {
      const table = {
        0: AccountType.cash,
        1: AccountType.checking,
        2: AccountType.savings,
        3: AccountType.card,
        4: AccountType.prepaid,
        5: AccountType.investment,
        6: AccountType.insurance,
        7: AccountType.other,
      };
      table.forEach((code, type) {
        expect(type.code, code);
        expect(AccountType.fromCode(code), type);
      });
    });

    test('fromCode rejects an unknown code', () {
      expect(() => AccountType.fromCode(-1), throwsA(isA<UnknownCode>()));
    });

    test('a new type is appended, so old codes still load the same type', () {
      const oldFixtureCodes = {
        0: AccountType.cash,
        1: AccountType.checking,
        2: AccountType.savings,
        3: AccountType.card,
        4: AccountType.prepaid,
        5: AccountType.investment,
        6: AccountType.insurance,
        7: AccountType.other,
      };
      oldFixtureCodes.forEach((code, type) {
        expect(AccountType.fromCode(code), type);
      });
      expect(AccountType.loan.code, 8);
      expect(AccountType.overdraft.code, 9);
    });
  });

  group('CategoryKind', () {
    test('codes never change, persistence writes them', () {
      const table = {0: CategoryKind.income, 1: CategoryKind.expense};
      table.forEach((code, kind) {
        expect(kind.code, code);
        expect(CategoryKind.fromCode(code), kind);
      });
    });

    test('fromCode rejects an unknown code', () {
      expect(() => CategoryKind.fromCode(-1), throwsA(isA<UnknownCode>()));
    });
  });

  group('EntryKind', () {
    test('codes never change and decode', () {
      const table = {
        0: EntryKind.income,
        1: EntryKind.expense,
        2: EntryKind.transfer,
      };
      table.forEach((code, kind) {
        expect(kind.code, code);
        expect(EntryKind.fromCode(code), kind);
      });
    });

    test('fromCode rejects an unknown code', () {
      expect(() => EntryKind.fromCode(-1), throwsA(isA<UnknownCode>()));
    });
  });

  group('AttentionFix', () {
    test('codes never change and decode', () {
      expect(AttentionFix.chooseCategory.code, 0);
      expect(AttentionFix.fromCode(0), AttentionFix.chooseCategory);
    });

    test('fromCode rejects an unknown code', () {
      expect(() => AttentionFix.fromCode(-1), throwsA(isA<UnknownCode>()));
    });
  });

  group('PlanBlockCause', () {
    test('codes never change and decode', () {
      const table = {
        0: PlanBlockCause.zeroAmount,
        1: PlanBlockCause.categoryInBin,
        2: PlanBlockCause.categoryUnavailable,
        3: PlanBlockCause.categoryKindMismatch,
        4: PlanBlockCause.holderInBin,
        5: PlanBlockCause.holderUnavailable,
      };
      table.forEach((code, cause) {
        expect(cause.code, code);
        expect(PlanBlockCause.fromCode(code), cause);
      });
    });

    test('fromCode rejects an unknown code', () {
      expect(() => PlanBlockCause.fromCode(-1), throwsA(isA<UnknownCode>()));
    });
  });
}
