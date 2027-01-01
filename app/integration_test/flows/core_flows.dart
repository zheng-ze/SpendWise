import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:test_support/test_support.dart';

import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/accounts_robot.dart';
import '../support/robots/boot_robot.dart';
import '../support/robots/budgets_robot.dart';
import '../support/robots/import_robot.dart';
import '../support/robots/navigation_robot.dart';
import '../support/robots/settings_robot.dart';
import '../support/robots/transactions_robot.dart';
import '../support/seed.dart';

void coreFlows() {
  flowTest('expense', 'shows in History, balance and budget', _expense);
  flowTest('transfer', 'to a pocket keeps net worth', _transferToPocket);
  flowTest('archive-entry', 'restores and purges from the bin', _archive);
  flowTest('plan-recurrence', 'each occurrence exists once', _recurrence);
  flowTest('import', 'replaces contents', _import);
  flowTest('boot-failure', 'recovers on retry', _recover);
}

Future<void> _expense(FlowApp app) async {
  const name = 'Flow noodle lunch';
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final budgets = BudgetsRobot(app);
  final dining = app.ledger.categoryNamed('Dining');
  final checking = app.ledger.accountNamed(checkingAccount);
  final limit = Decimal.fromInt(500);
  final amount = Decimal.parse('12.34');
  await seedBudget(app, dining.id, limit);
  final balance = app.ledger.totalOf(checking) - amount;
  final spent = app.ledger.spentInMonth(dining, app.now) + amount;

  await transactions.addEntry(
    name: name,
    amount: '$amount',
    category: dining.name,
    account: checkingAccount,
  );

  await app.verifyAcrossRelaunch(() async {
    await transactions.expectInSearch(name);
    await accounts.openAndExpectBalance(checking, balance);
    await budgets.expectBudget(spent: spent, limit: limit);
  });
}

Future<void> _transferToPocket(FlowApp app) async {
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed(checkingAccount);
  final savings = app.ledger.accountNamed(savingsAccount);
  final amount = Decimal.parse('75.25');
  final netWorth = app.ledger.netWorth;
  final from = app.ledger.totalOf(checking) - amount;
  final to = app.ledger.totalOf(savings) + amount;
  final holiday = app.ledger.pocketNamed(savingsPocket);
  final pocketBalance = app.ledger.balanceOf(holiday.id) + amount;

  await transactions.addTransfer(
    name: 'Flow holiday top up',
    amount: '$amount',
    from: checkingAccount,
    to: savingsAccount,
    pocket: savingsPocket,
  );

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.netWorth, netWorth);
    await accounts.open();
    await accounts.expectNetWorth(netWorth);
    await accounts.expectBalance(checking, from);
    await accounts.expectBalance(savings, to);
    await accounts.expandPockets(savings);
    await accounts.expectPocketBalance(holiday, pocketBalance);
  });
}

Future<void> _archive(FlowApp app) async {
  const kept = 'Flow archive and restore';
  const purged = 'Flow archive and purge';
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final settings = SettingsRobot(app);
  final checking = app.ledger.accountNamed(checkingAccount);
  final first = await seedDining(app, kept, '-11');
  final second = await seedDining(app, purged, '-13');
  final withBoth = app.ledger.totalOf(checking);

  for (final name in [kept, purged]) {
    await transactions.openEntry(name);
    await transactions.binOpenEntry();
  }
  expect(app.ledger.state.binnedEntries.keys, {first.id, second.id});

  await settings.openRecycleBin();
  await settings.restoreFromBin(kept);
  await settings.purgeFromBin(purged);
  await settings.leaveRecycleBin();

  await app.verifyAcrossRelaunch(() async {
    await accounts.openAndExpectBalance(checking, withBoth - second.amount);
    expect(app.ledger.entriesNamed(kept), hasLength(1));
    expect(app.ledger.entriesNamed(purged), isEmpty);
    expect(app.ledger.state.binnedEntries, isEmpty);
  });
}

Future<void> _recurrence(FlowApp app) async {
  const name = 'Flow gym';
  final transactions = TransactionsRobot(app);
  final march = DateTime.utc(2026, 3, 15);
  final april = DateTime.utc(2026, 4, 15);
  final may = DateTime.utc(2026, 5, 15);

  await transactions.addEntry(
    name: name,
    amount: '30',
    category: 'Dining',
    account: checkingAccount,
    repeat: 'Every month',
  );
  expect(app.ledger.datesOf(name), [march]);

  await app.advanceTo(localDateTime(2026, 4, 15, 12));
  expect(app.ledger.datesOf(name), [march, april]);
  await app.relaunch();
  await app.relaunch();
  expect(app.ledger.datesOf(name), [march, april]);

  app.now = localDateTime(2026, 5, 16, 12);
  await app.relaunch();
  await app.relaunch();
  expect(app.ledger.datesOf(name), [march, april, may]);
  await transactions.expectInSearch(name);
}

Future<void> _import(FlowApp app) async {
  const importedName = 'Flow imported lunch';
  final accounts = AccountsRobot(app);
  final transactions = TransactionsRobot(app);
  ImportRobot(app).pickWorkbook(note: importedName);

  final settings = SettingsRobot(app);
  await settings.replaceFromMoneyManager();
  await settings.acknowledgeImport();

  await app.verifyAcrossRelaunch(() async {
    final state = app.ledger.state;
    expect(state.entries.values.map((entry) => entry.name), [importedName]);
    expect(state.plans, isEmpty);
    await transactions.expectInSearch(importedName);
    final cash = app.ledger.accountNamed('Cash');
    await accounts.openAndExpectBalance(cash, app.ledger.totalOf(cash));
  });
}

Future<void> _recover(FlowApp app) async {
  final boot = BootRobot(app);
  await app.background();
  await app.close();
  await app.resume();
  final good = app.databaseFile.readAsBytesSync();
  app.databaseFile.writeAsBytesSync(utf8.encode('not a database ' * 100));

  await app.launch();
  await boot.expectLoadFailure();

  app.databaseFile.writeAsBytesSync(good);
  await boot.retry();

  expect(app.ledger.state.entries, isNotEmpty);
  await NavigationRobot(app).openHistory();
}
