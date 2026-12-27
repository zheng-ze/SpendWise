import 'package:domain/domain.dart';

import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/budgets_robot.dart';

void budgetFlows() {
  flowTest('budget', 'create, edit and delete', _budget);
}

Future<void> _expectBudget(
  FlowApp app,
  TransactionCategory category,
  Decimal limit,
) {
  final budgets = BudgetsRobot(app);
  final spent = app.ledger.spentInMonth(category, app.now);
  return app.verifyAcrossRelaunch(
    () => budgets.expectBudget(spent: spent, limit: limit),
  );
}

Future<void> _budget(FlowApp app) async {
  final budgets = BudgetsRobot(app);
  final dining = app.ledger.categoryNamed('Dining');
  final first = Decimal.fromInt(400);
  final second = Decimal.fromInt(650);

  await budgets.addBudget(category: dining.name, limit: first);
  await _expectBudget(app, dining, first);

  await budgets.changeLimit(
    spent: app.ledger.spentInMonth(dining, app.now),
    from: first,
    to: second,
  );
  await _expectBudget(app, dining, second);

  await budgets.deleteBudget(
    spent: app.ledger.spentInMonth(dining, app.now),
    limit: second,
  );
  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.state.budgets, isEmpty);
    await budgets.expectNoBudgets();
  });
}
