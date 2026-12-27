import 'package:domain/domain.dart';

import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/accounts_robot.dart';
import '../support/robots/budgets_robot.dart';
import '../support/robots/settings_robot.dart';
import '../support/robots/transactions_robot.dart';
import '../support/seed.dart';

const _checking = 'DBS Checking';
const _card = 'Amex Card';
const _savings = 'OCBC Savings';
const _pocket = 'Holiday';

void entryFlows() {
  flowTest('expense', 'shows in History, balance and budget', _expense);
  flowTest('income', 'raises the balance', _income);
  flowTest('transfer', 'to a pocket keeps net worth', _transferToPocket);
  flowTest('card-payment', 'moves money to the card', _cardPayment);
  flowTest('edit-entry', 'moves money to the edited account', _edit);
  flowTest('edit-transfer', 'keeps net worth', _editTransfer);
  flowTest('delete-entry', 'removes it for good', _delete);
  flowTest('archive-entry', 'restores and purges from the bin', _archive);
}

Future<void> _expense(FlowApp app) async {
  const name = 'Flow noodle lunch';
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final budgets = BudgetsRobot(app);
  final dining = app.ledger.categoryNamed('Dining');
  final checking = app.ledger.accountNamed(_checking);
  final limit = Decimal.fromInt(500);
  final amount = Decimal.parse('12.34');
  await seedBudget(app, dining.id, limit);
  final balance = app.ledger.totalOf(checking) - amount;
  final spent = app.ledger.spentInMonth(dining, app.now) + amount;

  await transactions.addEntry(
    name: name,
    amount: '$amount',
    category: dining.name,
    account: _checking,
  );

  await app.verifyAcrossRelaunch(() async {
    await transactions.expectInSearch(name);
    await accounts.openAndExpectBalance(checking, balance);
    await budgets.expectBudget(spent: spent, limit: limit);
  });
}

Future<void> _income(FlowApp app) async {
  const name = 'Flow side job';
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed(_checking);
  final amount = Decimal.parse('45.60');
  final balance = app.ledger.totalOf(checking) + amount;

  await transactions.addEntry(
    kind: 'Income',
    name: name,
    amount: '$amount',
    category: 'Salary',
    account: _checking,
  );

  await app.verifyAcrossRelaunch(() async {
    await transactions.expectInSearch(name);
    await accounts.openAndExpectBalance(checking, balance);
  });
}

Future<void> _transferToPocket(FlowApp app) async {
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed(_checking);
  final savings = app.ledger.accountNamed(_savings);
  final amount = Decimal.parse('75.25');
  final netWorth = app.ledger.netWorth;
  final from = app.ledger.totalOf(checking) - amount;
  final to = app.ledger.totalOf(savings) + amount;
  final holiday = app.ledger.pocketNamed(_pocket);
  final pocketBalance = app.ledger.balanceOf(holiday.id) + amount;

  await transactions.addTransfer(
    name: 'Flow holiday top up',
    amount: '$amount',
    from: _checking,
    to: _savings,
    pocket: _pocket,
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

Future<void> _cardPayment(FlowApp app) async {
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed(_checking);
  final card = app.ledger.accountNamed(_card);
  final amount = Decimal.parse('50');
  final netWorth = app.ledger.netWorth;
  final from = app.ledger.totalOf(checking) - amount;
  final owed = app.ledger.totalOf(card) + amount;

  await transactions.addTransfer(
    name: 'Flow card payment',
    amount: '$amount',
    from: _checking,
    to: _card,
  );

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.netWorth, netWorth);
    expect(app.ledger.totalOf(card), owed);
    await accounts.openAndExpectBalance(checking, from);
  });
}

Future<Entry> _seedDining(FlowApp app, String name, String amount) => seedEntry(
  app,
  name,
  amount,
  categoryID: app.ledger.categoryNamed('Dining').id,
);

Future<void> _edit(FlowApp app) async {
  const name = 'Flow edit me';
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed(_checking);
  final savings = app.ledger.accountNamed(_savings);
  final checkingBefore = app.ledger.totalOf(checking);
  final savingsBefore = app.ledger.totalOf(savings);
  final holiday = app.ledger.pocketNamed(_pocket);
  final edited = Decimal.parse('31.50');
  await _seedDining(app, name, '-20');

  await transactions.openEntry(name);
  await transactions.enterAmount('$edited');
  await transactions.moveToPocket(account: _savings, pocket: _pocket);
  await transactions.updateEntry();

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.entryNamed(name).amount, -edited);
    expect(app.ledger.entryNamed(name).sourceID, holiday.id);
    await accounts.openAndExpectBalance(checking, checkingBefore);
    await accounts.expectBalance(savings, savingsBefore - edited);
  });
}

Future<void> _editTransfer(FlowApp app) async {
  const name = 'Flow move funds';
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed(_checking);
  final savings = app.ledger.accountNamed(_savings);
  final netWorth = app.ledger.netWorth;
  final from = app.ledger.totalOf(checking);
  final to = app.ledger.totalOf(savings);
  final edited = Decimal.parse('65');
  await seedEntry(app, name, '40', destinationID: savings.id);

  await transactions.openEntry(name);
  await transactions.enterAmount('$edited');
  await transactions.updateEntry();

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.netWorth, netWorth);
    await accounts.openAndExpectBalance(checking, from - edited);
    await accounts.expectBalance(savings, to + edited);
  });
}

Future<void> _delete(FlowApp app) async {
  const name = 'Flow delete me';
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed(_checking);
  final balance = app.ledger.totalOf(checking);
  final entry = await _seedDining(app, name, '-18.75');

  await transactions.swipeAwayEntry(entry.id);

  await app.verifyAcrossRelaunch(() async {
    await accounts.openAndExpectBalance(checking, balance);
    expect(app.ledger.entriesNamed(name), isEmpty);
    expect(app.ledger.state.binnedEntries, isEmpty);
  });
}

Future<void> _archive(FlowApp app) async {
  const kept = 'Flow archive and restore';
  const purged = 'Flow archive and purge';
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final settings = SettingsRobot(app);
  final checking = app.ledger.accountNamed(_checking);
  final first = await _seedDining(app, kept, '-11');
  final second = await _seedDining(app, purged, '-13');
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
