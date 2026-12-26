import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/flow_app.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/app_robot.dart';
import '../support/robots/budget_robot.dart';
import '../support/settle.dart';

void budgetFlows() {
  flowTest('budget', 'create, edit and delete', _budget);
}

String _amounts(FlowApp app, TransactionCategory category, int limit) =>
    budgetAmounts(
      app.ledger.spentInMonth(category, app.now),
      Decimal.fromInt(limit),
    );

Future<void> _expectBudget(FlowApp app, AppRobot robot, String amounts) =>
    app.verifyAcrossRelaunch(() async {
      await robot.openBudgets();
      await robot.tester.waitFor(find.text(amounts));
    });

Future<void> _budget(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  final dining = app.ledger.categoryNamed('Dining');

  await robot.openBudgets();
  await robot.tapText('Add budget');
  await robot.tapText('Category');
  await robot.tapText(dining.name);
  await robot.enterLimit('400');
  await robot.tapButton('Save budget');
  await _expectBudget(app, robot, _amounts(app, dining, 400));

  await robot.openBudgetEditor(_amounts(app, dining, 400));
  await robot.tapText('Change limit');
  await robot.enterLimit('650');
  await robot.tapButton('Save');
  await robot.leaveDetail();
  await _expectBudget(app, robot, _amounts(app, dining, 650));

  await robot.openBudgetEditor(_amounts(app, dining, 650));
  await robot.tapText('Delete budget');
  await robot.confirmDelete();
  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.state.budgets, isEmpty);
    await robot.openBudgets();
    await tester.waitFor(robot.shownText('Give your spending a limit'));
  });
}
