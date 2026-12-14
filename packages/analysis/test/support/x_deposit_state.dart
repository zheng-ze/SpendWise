import 'package:domain/domain.dart';
import 'package:test_support/test_support.dart';

const depositCategoryID = '00000000-0000-4000-8000-0000000000c1';

final depositToday = DateTime.utc(2027, 5, 15);
final depositTomorrow = DateTime.utc(2027, 5, 16);

LedgerState depositState() {
  final state = LedgerState()
    ..addCategory(
      TransactionCategory(
        id: depositCategoryID,
        name: 'Salary',
        kind: CategoryKind.income,
        colorHex: '#000000',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      ),
    )
    ..addAccount(Account(id: testId(1), name: 'Cash', type: AccountType.cash))
    ..addAccount(Account(id: testId(2), name: 'Bank', type: AccountType.cash));
  addDeposit(state, 1, sourceID: testId(1), date: DateTime.utc(2027, 1, 1));
  return state;
}

void addDeposit(
  LedgerState state,
  int n, {
  required String sourceID,
  required DateTime date,
  String amount = '100.00',
}) {
  state.addEntry(
    Entry(
      id: testId(900 + n),
      amount: Decimal.parse(amount),
      name: 'deposit',
      sourceID: sourceID,
      categoryID: depositCategoryID,
      date: date,
    ),
  );
}
