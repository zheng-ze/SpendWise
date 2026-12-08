import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  test('only cash, checking, savings and prepaid count as spendable', () {
    const expected = {
      AccountType.cash: true,
      AccountType.checking: true,
      AccountType.savings: true,
      AccountType.prepaid: true,
      AccountType.card: false,
      AccountType.investment: false,
      AccountType.insurance: false,
      AccountType.other: false,
      AccountType.loan: false,
      AccountType.overdraft: false,
    };

    final actual = {
      for (final type in AccountType.values) type: type.countsAsSpendable,
    };

    expect(expected.length, AccountType.values.length);
    expect(actual, expected);
  });
}
