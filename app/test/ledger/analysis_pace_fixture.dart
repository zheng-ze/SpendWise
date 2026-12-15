import 'package:spendwise/ledger/ledger.dart';
import 'package:test_support/test_support.dart';

void addPaceHistoryToLedger(Ledger ledger) {
  ledger.commands.addAccount(paceAccount());
  paceCategories().forEach(ledger.commands.addCategory);
  paceEntries().forEach(ledger.commands.addEntry);
}
