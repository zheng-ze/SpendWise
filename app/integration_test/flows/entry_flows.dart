import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/format/money_format.dart';

import '../support/flow_app.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/app_robot.dart';
import '../support/robots/budget_robot.dart';
import '../support/robots/entry_robot.dart';
import '../support/seed.dart';
import '../support/settle.dart';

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

Future<void> _expectBalance(
  AppRobot robot,
  Account account,
  Decimal balance,
) async {
  await robot.openAccounts();
  await robot.expectAccountBalance(account, balance);
}

Future<void> _expense(WidgetTester tester, FlowApp app) async {
  const name = 'Flow noodle lunch';
  final robot = AppRobot(tester);
  final dining = app.ledger.categoryNamed('Dining');
  final checking = app.ledger.accountNamed(_checking);
  final limit = Decimal.fromInt(500);
  final amount = Decimal.parse('12.34');
  app.ledger.commands.addBudget(dining.id, limit);
  final balance = app.ledger.totalOf(checking) - amount;
  final spent = app.ledger.spentInMonth(dining, app.now) + amount;
  await tester.settle();

  await robot.addEntry(
    name: name,
    amount: '$amount',
    category: dining.name,
    account: _checking,
  );

  await app.verifyAcrossRelaunch(() async {
    await robot.searchHistory(name);
    await tester.waitFor(robot.shownText(name));
    await _expectBalance(robot, checking, balance);
    await robot.openBudgets();
    await tester.waitFor(find.text(budgetAmounts(spent, limit)));
  });
}

Future<void> _income(WidgetTester tester, FlowApp app) async {
  const name = 'Flow side job';
  final robot = AppRobot(tester);
  final checking = app.ledger.accountNamed(_checking);
  final amount = Decimal.parse('45.60');
  final balance = app.ledger.totalOf(checking) + amount;

  await robot.addEntry(
    kind: 'Income',
    name: name,
    amount: '$amount',
    category: 'Salary',
    account: _checking,
  );

  await app.verifyAcrossRelaunch(() async {
    await robot.searchHistory(name);
    await tester.waitFor(robot.shownText(name));
    await _expectBalance(robot, checking, balance);
  });
}

Future<void> _transferToPocket(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  final checking = app.ledger.accountNamed(_checking);
  final savings = app.ledger.accountNamed(_savings);
  final amount = Decimal.parse('75.25');
  final netWorth = app.ledger.netWorth;
  final from = app.ledger.totalOf(checking) - amount;
  final to = app.ledger.totalOf(savings) + amount;
  final holiday = app.ledger.pocketNamed(_pocket);
  final pocketBalance = app.ledger.balanceOf(holiday.id) + amount;

  await robot.addTransfer(
    name: 'Flow holiday top up',
    amount: '$amount',
    from: _checking,
    to: _savings,
    pocket: _pocket,
  );

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.netWorth, netWorth);
    await _expectBalance(robot, checking, from);
    await robot.expectAccountBalance(savings, to);
    await tester.waitFor(find.text(formatSignedMoney(netWorth)));
    await robot.expandPockets(savings);
    await robot.expectPocketBalance(holiday, pocketBalance);
  });
}

Future<void> _cardPayment(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  final checking = app.ledger.accountNamed(_checking);
  final card = app.ledger.accountNamed(_card);
  final amount = Decimal.parse('50');
  final netWorth = app.ledger.netWorth;
  final from = app.ledger.totalOf(checking) - amount;
  final owed = app.ledger.totalOf(card) + amount;

  await robot.addTransfer(
    name: 'Flow card payment',
    amount: '$amount',
    from: _checking,
    to: _card,
  );

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.netWorth, netWorth);
    expect(app.ledger.totalOf(card), owed);
    await _expectBalance(robot, checking, from);
  });
}

Entry _seedDining(FlowApp app, String name, String amount) => seedEntry(
  app,
  name,
  amount,
  categoryID: app.ledger.categoryNamed('Dining').id,
);

Future<void> _edit(WidgetTester tester, FlowApp app) async {
  const name = 'Flow edit me';
  final robot = AppRobot(tester);
  final checking = app.ledger.accountNamed(_checking);
  final savings = app.ledger.accountNamed(_savings);
  final checkingBefore = app.ledger.totalOf(checking);
  final savingsBefore = app.ledger.totalOf(savings);
  final holiday = app.ledger.pocketNamed(_pocket);
  final edited = Decimal.parse('31.50');
  _seedDining(app, name, '-20');
  await tester.settle();

  await robot.openEntry(name);
  await robot.enterAmount('$edited');
  await robot.choosePocket('account', _savings, _pocket);
  await robot.updateEntry();

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.entryNamed(name).amount, -edited);
    expect(app.ledger.entryNamed(name).sourceID, holiday.id);
    await _expectBalance(robot, checking, checkingBefore);
    await robot.expectAccountBalance(savings, savingsBefore - edited);
  });
}

Future<void> _editTransfer(WidgetTester tester, FlowApp app) async {
  const name = 'Flow move funds';
  final robot = AppRobot(tester);
  final checking = app.ledger.accountNamed(_checking);
  final savings = app.ledger.accountNamed(_savings);
  final netWorth = app.ledger.netWorth;
  final from = app.ledger.totalOf(checking);
  final to = app.ledger.totalOf(savings);
  final edited = Decimal.parse('65');
  seedEntry(app, name, '40', destinationID: savings.id);
  await tester.settle();

  await robot.openEntry(name);
  await robot.enterAmount('$edited');
  await robot.updateEntry();

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.netWorth, netWorth);
    await _expectBalance(robot, checking, from - edited);
    await robot.expectAccountBalance(savings, to + edited);
  });
}

Future<void> _delete(WidgetTester tester, FlowApp app) async {
  const name = 'Flow delete me';
  final robot = AppRobot(tester);
  final checking = app.ledger.accountNamed(_checking);
  final balance = app.ledger.totalOf(checking);
  final entry = _seedDining(app, name, '-18.75');
  await tester.settle();

  await robot.open('History');
  final row = find.byKey(ValueKey(entry.id));
  await robot.scrollTo(row);
  await robot.swipeLeft(row);
  await robot.confirmDelete();

  await app.verifyAcrossRelaunch(() async {
    await _expectBalance(robot, checking, balance);
    expect(app.ledger.entriesNamed(name), isEmpty);
    expect(app.ledger.state.binnedEntries, isEmpty);
  });
}

Future<void> _archive(WidgetTester tester, FlowApp app) async {
  const kept = 'Flow archive and restore';
  const purged = 'Flow archive and purge';
  final robot = AppRobot(tester);
  final checking = app.ledger.accountNamed(_checking);
  final first = _seedDining(app, kept, '-11');
  final second = _seedDining(app, purged, '-13');
  final withBoth = app.ledger.totalOf(checking);
  await tester.settle();

  for (final name in [kept, purged]) {
    await robot.openEntry(name);
    await robot.tapKey('edit-entry-delete');
  }
  expect(app.ledger.state.binnedEntries.keys, {first.id, second.id});

  await robot.openRecycleBin();
  await robot.swipeRight(robot.shownText(kept));
  await robot.swipeLeft(robot.shownText(purged));
  await robot.confirmDelete();
  await robot.back();

  await app.verifyAcrossRelaunch(() async {
    await _expectBalance(robot, checking, withBoth - second.amount);
    expect(app.ledger.entriesNamed(kept), hasLength(1));
    expect(app.ledger.entriesNamed(purged), isEmpty);
    expect(app.ledger.state.binnedEntries, isEmpty);
  });
}
