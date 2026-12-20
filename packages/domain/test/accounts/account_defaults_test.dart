import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  test('a new account is active, counts in net worth and has no transfer '
      'expense flag or statement day', () {
    final account = Account(name: 'Wallet', type: AccountType.cash);

    expect(account.incomingTransfersAsExpenses, isFalse);
    expect(account.includeInNetWorth, isTrue);
    expect(account.statementDay, isNull);
    expect(account.lifecycle, LifecycleState.active);
    expect(account.subPocketIDs, isEmpty);
  });
}
