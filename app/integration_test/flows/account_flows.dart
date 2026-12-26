import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/flow_app.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/app_robot.dart';
import '../support/robots/form_robot.dart';
import '../support/settle.dart';

const _account = 'Flow wallet';
const _pocket = 'Flow jar';
const _binnedPocket = '$_account/$_pocket';

void accountFlows() {
  flowTest('account-lifecycle', 'create, bin, restore, purge', _lifecycle);
  flowTest('account-edit', 'changes the balance', _edit);
}

Future<void> _startAdding(AppRobot robot) async {
  await robot.openAccounts();
  await robot.tap(find.byTooltip('Add account'));
}

Future<void> _createAccount(AppRobot robot) async {
  await _startAdding(robot);
  await robot.typeInto('Name', _account);
  await robot.typeInto('Opening balance', '250');
  await robot.tapButton('Save');
}

Future<void> _createPocket(AppRobot robot) async {
  await _startAdding(robot);
  await robot.tapText('Subpocket');
  await robot.typeInto('Name', _pocket);
  await robot.tapText('Select');
  await robot.tapText(_account);
  await robot.tapButton('Save');
}

Future<void> _lifecycle(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await _createAccount(robot);
  await _createPocket(robot);
  final account = app.ledger.accountNamed(_account);
  final pocket = app.ledger.pocketNamed(_pocket);
  final opening = Decimal.fromInt(250);

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.totalOf(account), opening);
    await robot.openAccounts();
    await robot.expectAccountBalance(account, opening);
  });

  await _binPocket(robot, account, pocket);
  await _restoreThenPurge(app, robot, account, pocket);
  expect(app.ledger.state.activeSources, contains(account.id));
  expect(app.ledger.state.moneySources.keys, isNot(contains(pocket.id)));

  await _binAccount(robot, account);
  await app.relaunch();
  expect(app.ledger.state.activeSources, isNot(contains(account.id)));

  await robot.openRecycleBin();
  await robot.swipeRight(robot.shownText(_account));
  await robot.back();
  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.state.activeSources, contains(account.id));
    await robot.openAccounts();
    await robot.expectAccountBalance(account, opening);
  });
}

Future<void> _binPocket(
  AppRobot robot,
  Account account,
  SubPocket pocket,
) async {
  await robot.openAccounts();
  await robot.expandPockets(account);
  await robot.swipeLeft(find.byKey(ValueKey('pocket-${pocket.id}')));
  await robot.confirmDelete();
}

Future<void> _binAccount(AppRobot robot, Account account) async {
  await robot.openAccounts();
  await robot.swipeLeft(find.byKey(ValueKey('account-${account.id}')));
  await robot.confirmDelete();
}

Future<void> _restoreThenPurge(
  FlowApp app,
  AppRobot robot,
  Account account,
  SubPocket pocket,
) async {
  await app.relaunch();
  await robot.openRecycleBin();
  await robot.swipeRight(robot.shownText(_binnedPocket));
  await robot.back();
  await _binPocket(robot, account, pocket);
  await robot.openRecycleBin();
  await robot.swipeLeft(robot.shownText(_binnedPocket));
  await robot.confirmDelete();
  await robot.back();
  await app.relaunch();
}

Future<void> _edit(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  final checking = app.ledger.accountNamed('DBS Checking');
  final balance = Decimal.fromInt(1234);

  await robot.openAccounts();
  await robot.swipeRight(find.byKey(ValueKey('account-${checking.id}')));
  await tester.waitFor(robot.shownText('Edit Account'));
  await robot.typeInto('Balance', '$balance');
  await robot.tapButton('Save');

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.totalOf(checking), balance);
    await robot.openAccounts();
    await robot.expectAccountBalance(checking, balance);
  });
}
