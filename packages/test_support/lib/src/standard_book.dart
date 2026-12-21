import 'package:domain/domain.dart';
import 'package:test_support/src/ledger_fixtures.dart';
import 'package:test_support/src/standard_ids.dart';

void addStandardAccounts(LedgerState state) {
  state
    ..addAccount(
      testAccount(id: checkingID, name: 'Checking', type: AccountType.checking),
    )
    ..addAccount(
      testAccount(id: savingsID, name: 'Savings', type: AccountType.savings),
    );
}

void addStandardCategories(LedgerState state) {
  state
    ..addCategory(testCategory(id: foodID, name: 'Food'))
    ..addCategory(
      testCategory(id: payID, name: 'Pay', kind: CategoryKind.income),
    )
    ..addCategory(
      testCategory(id: hiddenID, name: 'Hidden', includeInAnalysis: false),
    );
}

LedgerState standardBook() {
  final state = LedgerState();
  addStandardAccounts(state);
  addStandardCategories(state);
  return state;
}
