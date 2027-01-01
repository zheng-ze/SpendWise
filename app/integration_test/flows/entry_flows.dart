import 'package:domain/domain.dart';

import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/accounts_robot.dart';
import '../support/robots/transactions_robot.dart';
import '../support/seed.dart';

const _card = 'Amex Card';

void entryFlows() {
  flowTest('income', 'raises the balance', _income);
  flowTest('card-payment', 'moves money to the card', _cardPayment);
  flowTest('edit-entry', 'moves money to the edited account', _edit);
  flowTest('edit-transfer', 'keeps net worth', _editTransfer);
  flowTest('delete-entry', 'removes it for good', _delete);
}

Future<void> _income(FlowApp app) async {
  const name = 'Flow side job';
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed(checkingAccount);
  final amount = Decimal.parse('45.60');
  final balance = app.ledger.totalOf(checking) + amount;

  await transactions.addEntry(
    kind: 'Income',
    name: name,
    amount: '$amount',
    category: 'Salary',
    account: checkingAccount,
  );

  await app.verifyAcrossRelaunch(() async {
    await transactions.expectInSearch(name);
    await accounts.openAndExpectBalance(checking, balance);
  });
}

Future<void> _cardPayment(FlowApp app) async {
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed(checkingAccount);
  final card = app.ledger.accountNamed(_card);
  final amount = Decimal.parse('50');
  final netWorth = app.ledger.netWorth;
  final from = app.ledger.totalOf(checking) - amount;
  final owed = app.ledger.totalOf(card) + amount;

  await transactions.addTransfer(
    name: 'Flow card payment',
    amount: '$amount',
    from: checkingAccount,
    to: _card,
  );

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.netWorth, netWorth);
    expect(app.ledger.totalOf(card), owed);
    await accounts.openAndExpectBalance(checking, from);
  });
}

Future<void> _edit(FlowApp app) async {
  const name = 'Flow edit me';
  final transactions = TransactionsRobot(app);
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed(checkingAccount);
  final savings = app.ledger.accountNamed(savingsAccount);
  final checkingBefore = app.ledger.totalOf(checking);
  final savingsBefore = app.ledger.totalOf(savings);
  final holiday = app.ledger.pocketNamed(savingsPocket);
  final edited = Decimal.parse('31.50');
  await seedDining(app, name, '-20');

  await transactions.openEntry(name);
  await transactions.enterAmount('$edited');
  await transactions.moveToPocket(
    account: savingsAccount,
    pocket: savingsPocket,
  );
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
  final checking = app.ledger.accountNamed(checkingAccount);
  final savings = app.ledger.accountNamed(savingsAccount);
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
  final checking = app.ledger.accountNamed(checkingAccount);
  final balance = app.ledger.totalOf(checking);
  final entry = await seedDining(app, name, '-18.75');

  await transactions.swipeAwayEntry(entry.id);

  await app.verifyAcrossRelaunch(() async {
    await accounts.openAndExpectBalance(checking, balance);
    expect(app.ledger.entriesNamed(name), isEmpty);
    expect(app.ledger.state.binnedEntries, isEmpty);
  });
}
