import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/builders.dart';

void main() {
  test('purging a category kept by an entry removes its plans', () {
    final plan = RecurringPlan(
      id: uuid(4),
      template: EntryTemplate(
        amount: money(-5),
        name: 'plan',
        sourceID: uuid(1),
        categoryID: uuid(2),
      ),
      frequency: RecurrenceFrequency.monthly,
      anchor: DateTime.utc(2026, 2),
      lastResolvedDate: DateTime.utc(2026),
    );
    final ledger = LedgerState()
      ..addAccount(account(uuid(1)))
      ..addCategory(category(uuid(2)))
      ..addEntry(entry(id: uuid(3), sourceID: uuid(1), categoryID: uuid(2)))
      ..addPlan(plan)
      ..deleteCategory(uuid(2));

    final changes = ledger.purgeCategory(uuid(2));

    expect(changes, contains(DeletePlan(uuid(4))));
    expect(ledger.plans, isEmpty);
  });
}
