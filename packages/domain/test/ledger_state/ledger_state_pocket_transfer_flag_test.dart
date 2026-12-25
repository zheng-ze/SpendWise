import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/builders.dart';

LedgerState _ledger(AccountType type) =>
    LedgerState()..addAccount(account(uuid(1), type: type));

SubPocket get _flagged => pocket(uuid(2), incomingTransfersAsExpenses: true);

bool? _isFlagged(LedgerState ledger) =>
    ledger.moneySources[uuid(2)]?.incomingTransfersAsExpenses;

void main() {
  test('a pocket added under an ineligible account is not flagged', () {
    final ledger = _ledger(AccountType.checking);

    final changes = ledger.addPocket(_flagged, uuid(1));

    expect(_isFlagged(ledger), isFalse);
    expect(changes, contains(UpsertPocket(pocket(uuid(2)))));
  });

  test('a pocket under an ineligible account cannot be flagged', () {
    final ledger = _ledger(AccountType.checking)
      ..addPocket(pocket(uuid(2)), uuid(1))
      ..updatePocket(_flagged);

    expect(_isFlagged(ledger), isFalse);
  });

  test('an eligible account keeps the pocket flag', () {
    final ledger = _ledger(AccountType.savings)..addPocket(_flagged, uuid(1));

    expect(_isFlagged(ledger), isTrue);
  });

  test('moving the account to an ineligible type clears the pocket flag', () {
    final ledger = _ledger(AccountType.savings)..addPocket(_flagged, uuid(1));

    final changes = ledger.updateAccount(
      account(uuid(1), type: AccountType.checking),
    );

    expect(_isFlagged(ledger), isFalse);
    expect(changes, contains(UpsertPocket(pocket(uuid(2)))));
  });
}
