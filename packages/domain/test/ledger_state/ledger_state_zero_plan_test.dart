import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/builders.dart';

RecurringPlan _plan(int amount) => RecurringPlan(
  id: uuid(2),
  template: EntryTemplate(
    amount: money(amount),
    name: 'plan',
    sourceID: uuid(1),
  ),
  frequency: RecurrenceFrequency.monthly,
  anchor: DateTime.utc(2026, 2),
  lastResolvedDate: DateTime.utc(2026),
);

LedgerState _ledger() => LedgerState()..addAccount(account(uuid(1)));

void main() {
  test('a plan with no amount is not added', () {
    final ledger = _ledger();

    expect(() => ledger.addPlan(_plan(0)), throwsA(const ZeroAmount()));
    expect(ledger.plans, isEmpty);
  });

  test('a plan cannot be updated to no amount', () {
    final ledger = _ledger()..addPlan(_plan(-5));

    expect(() => ledger.updatePlan(_plan(0)), throwsA(const ZeroAmount()));
    expect(ledger.plans, {uuid(2): _plan(-5)});
  });
}
