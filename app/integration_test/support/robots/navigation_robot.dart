import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/shell/open_rail.dart';

import '../flow_app.dart';
import '../screen_driver.dart';

const _sidebar = ValueKey<String>('sidebar');
const _phoneBar = ValueKey<String>('phone-bar');
const _navigationKeys = <Key>[_sidebar, openRailKey, _phoneBar];

class NavigationRobot {
  new(FlowApp app) : _driver = ScreenDriver(app.tester);

  final ScreenDriver _driver;

  Finder get _navigation =>
      find.byWidgetPredicate((widget) => _navigationKeys.contains(widget.key));

  Future<void> openOverview() => _open('Overview');

  Future<void> openHistory() => _open('History');

  Future<void> openSettings() => _open('Settings');

  Future<void> openAccounts() => _openMoney('Accounts');

  Future<void> openBudgets() => _openMoney('Budgets');

  Future<void> openPlans() => _openMoney('Plans');

  Future<void> startEntry() {
    final desktop = find.byKey(_sidebar).evaluate().isNotEmpty;
    return _open(desktop ? 'Add entry' : 'Add');
  }

  Future<void> _openMoney(String segment) async {
    await _open('Money');
    await _driver.tapText(segment);
  }

  Future<void> _open(String destination) => _driver.tap(
    find.descendant(of: _navigation, matching: find.text(destination)),
  );
}
