import 'package:domain/domain.dart';
import 'package:test_support/test_support.dart';

import 'flow_app.dart';
import 'ledger_queries.dart';

Entry seedEntry(
  FlowApp app,
  String name,
  String amount, {
  String? categoryID,
  String? destinationID,
}) {
  final entry = testEntry(
    date: app.now,
    amount: dec(amount),
    name: name,
    categoryID: categoryID,
    sourceID: app.ledger.accountNamed('DBS Checking').id,
    destinationID: destinationID,
  );
  app.ledger.commands.addEntry(entry);
  return entry;
}
