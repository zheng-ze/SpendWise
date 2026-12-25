import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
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
      8: AccountType.loan,
      9: AccountType.overdraft,
    };

    final decoded = {
      for (final code in table.keys) code: AccountType.fromCode(code),
    };

    expect(decoded, table);
    expect(table.length, AccountType.values.length);
    expect(table.values.map((type) => type.code), table.keys);
  });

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
