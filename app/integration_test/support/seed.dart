import 'package:domain/domain.dart';
import 'package:test_support/test_support.dart';

import 'flow_app.dart';
import 'ledger_queries.dart';
import 'settle.dart';

const checkingAccount = 'DBS Checking';
const savingsAccount = 'OCBC Savings';
const savingsPocket = 'Holiday';

Future<Entry> seedEntry(
  FlowApp app,
  String name,
  String amount, {
  String? categoryID,
  String? destinationID,
}) async {
  final entry = testEntry(
    date: app.now,
    amount: dec(amount),
    name: name,
    categoryID: categoryID,
    sourceID: app.ledger.accountNamed(checkingAccount).id,
    destinationID: destinationID,
  );
  app.ledger.commands.addEntry(entry);
  await app.tester.settle();
  return entry;
}

Future<Entry> seedDining(FlowApp app, String name, String amount) => seedEntry(
  app,
  name,
  amount,
  categoryID: app.ledger.categoryNamed('Dining').id,
);

Future<void> seedBudget(FlowApp app, String categoryID, Decimal limit) async {
  app.ledger.commands.addBudget(categoryID, limit);
  await app.tester.settle();
}
