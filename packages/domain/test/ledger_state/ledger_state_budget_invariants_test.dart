import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';

void main() {
  String uuid(int n) =>
      '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

  final budgetID = uuid(1);

  LedgerState stateWith(Budget budget) =>
      LedgerState(budgets: {budget.id: budget});

  Matcher violationOf(int clause) => throwsA(
    isA<LedgerInvariantViolation>().having(
      (error) => error.message,
      'message',
      contains('invariant $clause'),
    ),
  );

  test('a budget with a zero limit violates invariant 17', () {
    final state = stateWith(
      Budget(id: budgetID, categoryID: null, limit: Decimal.zero),
    );

    expect(
      state.assertInvariants,
      throwsA(
        isA<LedgerInvariantViolation>().having(
          (error) => error.message,
          'message',
          allOf(
            contains('invariant 17'),
            contains('budget $budgetID has a nonpositive limit'),
          ),
        ),
      ),
    );
  });

  test('a budget with a negative limit violates invariant 17', () {
    final state = stateWith(
      Budget(id: budgetID, categoryID: null, limit: Decimal.fromInt(-1)),
    );

    expect(state.assertInvariants, violationOf(17));
  });

  test('a budget with a positive limit passes', () {
    final state = stateWith(
      Budget(id: budgetID, categoryID: null, limit: Decimal.parse('0.01')),
    );

    expect(state.assertInvariants, returnsNormally);
  });

  test('a budget referencing an unknown category is caught', () {
    final state = stateWith(
      Budget(id: budgetID, categoryID: uuid(9), limit: Decimal.fromInt(100)),
    );

    expect(state.assertInvariants, violationOf(16));
  });

  test('two overall budgets violate invariant 18', () {
    final state = LedgerState(
      budgets: {
        uuid(1): Budget(id: uuid(1), categoryID: null, limit: Decimal.one),
        uuid(2): Budget(id: uuid(2), categoryID: null, limit: Decimal.one),
      },
    );

    expect(state.assertInvariants, violationOf(18));
  });

  test('two budgets for one category violate invariant 18', () {
    final categoryID = uuid(9);
    final state = LedgerState(
      categories: {categoryID: category(categoryID)},
      budgets: {
        uuid(1): Budget(
          id: uuid(1),
          categoryID: categoryID,
          limit: Decimal.one,
        ),
        uuid(2): Budget(
          id: uuid(2),
          categoryID: categoryID,
          limit: Decimal.one,
        ),
      },
    );

    expect(state.assertInvariants, violationOf(18));
  });

  test('one overall budget and one category budget pass', () {
    final categoryID = uuid(9);
    final state = LedgerState(
      categories: {categoryID: category(categoryID)},
      budgets: {
        uuid(1): Budget(id: uuid(1), categoryID: null, limit: Decimal.one),
        uuid(2): Budget(
          id: uuid(2),
          categoryID: categoryID,
          limit: Decimal.one,
        ),
      },
    );

    expect(state.assertInvariants, returnsNormally);
  });
}
