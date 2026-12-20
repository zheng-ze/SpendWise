import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  test('an unknown code names its type and value', () {
    expect(const UnknownCode(9, 'AccountType').toString(), contains('9'));
    expect(
      const UnknownCode(9, 'AccountType').toString(),
      contains('AccountType'),
    );
  });

  test('an invariant violation names its clause and detail', () {
    const violation = LedgerInvariantViolation(4, 'missing account');

    expect(violation.message, contains('4'));
    expect(violation.toString(), violation.message);
    expect(violation.message, contains('missing account'));
  });
}
