import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/builders.dart';

void main() {
  test('purging a category kept by an entry removes its budget', () {
    final ledger = LedgerState()
      ..addAccount(account(uuid(1)))
      ..addCategory(category(uuid(2)))
      ..addEntry(entry(id: uuid(3), sourceID: uuid(1), categoryID: uuid(2)))
      ..addBudget(uuid(2), money(100))
      ..deleteCategory(uuid(2));
    final budgetID = ledger.budgets.keys.single;

    final changes = ledger.purgeCategory(uuid(2));

    expect(changes, contains(DeleteBudget(budgetID)));
    expect(ledger.budgets, isEmpty);
  });
}
