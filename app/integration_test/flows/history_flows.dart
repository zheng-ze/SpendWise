import '../support/flow_test.dart';
import '../support/robots/stats_robot.dart';
import '../support/robots/transactions_robot.dart';

const _name = 'Flow calendar coffee';

void historyFlows() {
  flowTest('history-calendar', 'shows the saved day', _calendar);
  flowTest('trends', 'opens a category from History', _trends);
}

Future<void> _addCoffee(TransactionsRobot transactions) =>
    transactions.addEntry(
      name: _name,
      amount: '7',
      category: 'Dining',
      account: 'DBS Checking',
    );

Future<void> _calendar(FlowApp app) async {
  final transactions = TransactionsRobot(app);
  await _addCoffee(transactions);

  await app.verifyAcrossRelaunch(() async {
    await transactions.openCalendar();
    await transactions.expectListed(_name);
    await transactions.previousMonth();
    await transactions.expectMonth('Feb 2026');
    transactions.expectNotListed(_name);
    await transactions.nextMonth();
    await transactions.expectListed(_name);
    await transactions.showList();
  });
}

Future<void> _trends(FlowApp app) async {
  final transactions = TransactionsRobot(app);
  final stats = StatsRobot(app);
  await _addCoffee(transactions);
  await app.relaunch();

  await transactions.openTrends();
  await stats.expectTrends();
  await stats.openCategory('Dining');
  await stats.revealEntry(_name);
}
