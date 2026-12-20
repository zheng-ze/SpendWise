import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/format/account_type_format.dart';

void main() {
  test('every account type has its own label', () {
    final labels = {
      for (final type in AccountType.values) type: accountTypeLabel(type),
    };

    expect(labels.values.toSet().length, AccountType.values.length);
    expect(labels[AccountType.card], 'Card');
    expect(labels[AccountType.checking], 'Checking');
  });
}
