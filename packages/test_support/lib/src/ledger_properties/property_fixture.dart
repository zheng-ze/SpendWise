import 'package:domain/domain.dart';
import 'package:test_support/builders.dart';
import 'package:test_support/src/ledger_properties/ledger_picks.dart';
import 'package:test_support/src/test_ids.dart';

LedgerState propertyFixture() {
  final checking = testId(accountIdBase);
  final savings = testId(accountIdBase + 1);
  final card = testId(accountIdBase + 2);
  final food = testId(categoryIdBase);
  final salary = testId(categoryIdBase + 1);
  return LedgerState()
    ..addAccount(account(checking, type: AccountType.checking))
    ..addAccount(account(savings, incomingTransfersAsExpenses: true))
    ..addAccount(account(card, type: AccountType.card, statementDay: 5))
    ..addPocket(pocket(testId(pocketIdBase)), savings)
    ..addCategory(category(food))
    ..addCategory(category(salary, kind: CategoryKind.income))
    ..addCategory(category(testId(categoryIdBase + 2), parent: food))
    ..addPlan(_plan(0, checking, food, RecurrenceFrequency.weekly))
    ..addPlan(_plan(1, card, null, RecurrenceFrequency.monthly, endDay: 70));
}

RecurringPlan _plan(
  int index,
  String sourceID,
  String? categoryID,
  RecurrenceFrequency frequency, {
  int? endDay,
}) => RecurringPlan(
  id: testId(planIdBase + index),
  template: EntryTemplate(
    amount: money(-20),
    name: 'plan $index',
    sourceID: sourceID,
    categoryID: categoryID,
  ),
  frequency: frequency,
  anchor: addDays(ledgerPropertyEpoch, 3),
  endDate: endDay == null ? null : addDays(ledgerPropertyEpoch, endDay),
  lastResolvedDate: ledgerPropertyEpoch,
);
