import 'package:domain/domain.dart';

import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/accounts_robot.dart';
import '../support/robots/settings_robot.dart';

const _account = 'Flow wallet';
const _pocket = 'Flow jar';
const _binnedPocket = '$_account/$_pocket';

void accountFlows() {
  flowTest('account-lifecycle', 'create, bin, restore, purge', _lifecycle);
  flowTest('account-edit', 'changes the balance', _edit);
}

Future<void> _lifecycle(FlowApp app) async {
  final accounts = AccountsRobot(app);
  final settings = SettingsRobot(app);
  await accounts.addAccount(name: _account, openingBalance: '250');
  await accounts.addPocket(name: _pocket, parent: _account);
  final account = app.ledger.accountNamed(_account);
  final pocket = app.ledger.pocketNamed(_pocket);
  final opening = Decimal.fromInt(250);

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.totalOf(account), opening);
    await accounts.open();
    await accounts.expectBalance(account, opening);
  });

  await accounts.binPocket(account, pocket);
  await _restoreThenPurge(app, account, pocket);
  expect(app.ledger.state.activeSources, contains(account.id));
  expect(app.ledger.state.moneySources.keys, isNot(contains(pocket.id)));

  await accounts.binAccount(account);
  await app.relaunch();
  expect(app.ledger.state.activeSources, isNot(contains(account.id)));

  await settings.openRecycleBin();
  await settings.restoreFromBin(_account);
  await settings.leaveRecycleBin();
  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.state.activeSources, contains(account.id));
    await accounts.open();
    await accounts.expectBalance(account, opening);
  });
}

Future<void> _restoreThenPurge(
  FlowApp app,
  Account account,
  SubPocket pocket,
) async {
  final accounts = AccountsRobot(app);
  final settings = SettingsRobot(app);
  await app.relaunch();
  await settings.openRecycleBin();
  await settings.restoreFromBin(_binnedPocket);
  await settings.leaveRecycleBin();
  await accounts.binPocket(account, pocket);
  await settings.openRecycleBin();
  await settings.purgeFromBin(_binnedPocket);
  await settings.leaveRecycleBin();
  await app.relaunch();
}

Future<void> _edit(FlowApp app) async {
  final accounts = AccountsRobot(app);
  final checking = app.ledger.accountNamed('DBS Checking');
  final balance = Decimal.fromInt(1234);

  await accounts.changeBalance(checking, balance);

  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.totalOf(checking), balance);
    await accounts.open();
    await accounts.expectBalance(checking, balance);
  });
}
