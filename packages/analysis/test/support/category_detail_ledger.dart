import 'package:domain/domain.dart';
import 'package:test_support/test_support.dart';

import '../category_detail_test.dart'
    show accountID, category, childID, mainID, today;

LedgerState seed() {
  final state = LedgerState();
  state.addAccount(
    Account(id: accountID, name: 'Bank', type: AccountType.checking),
  );
  state.addCategory(category(mainID));
  state.addCategory(category(childID, parent: mainID));
  return state;
}

void addExpense(
  LedgerState state,
  int id, {
  String bucket = childID,
  DateTime? date,
}) {
  state.addEntry(
    Entry(
      id: testId(id),
      name: 'Merchant',
      amount: Decimal.fromInt(-id),
      sourceID: accountID,
      categoryID: bucket,
      date: date ?? today,
    ),
  );
}
