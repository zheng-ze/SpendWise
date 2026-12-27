import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/transactions/daily_list/daily_transactions_screen.dart';
import 'package:spendwise/ui/transactions/entry/add_amount_block.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_form.dart';
import 'package:spendwise/ui/transactions/search/history_search_field.dart';

import '../flow_app.dart';
import '../screen_driver.dart';
import 'navigation_robot.dart';

class TransactionsRobot {
  new(FlowApp app)
    : _driver = ScreenDriver(app.tester),
      _navigation = NavigationRobot(app);

  final ScreenDriver _driver;
  final NavigationRobot _navigation;

  Future<void> addEntry({
    required String name,
    required String amount,
    String? category,
    String? account,
    String? kind,
    String? repeat,
  }) async {
    await _navigation.startEntry();
    if (kind != null) await _driver.tapText(kind, within: NewEntryForm);
    await enterAmount(amount);
    await _enterName(name);
    if (category != null) await _choose('category', category);
    if (account != null) await _choose('account', account);
    if (repeat != null) await _choose('repeat', repeat);
    await _save();
  }

  Future<void> addTransfer({
    required String name,
    required String amount,
    required String from,
    required String to,
    String? pocket,
  }) async {
    await _navigation.startEntry();
    await _driver.tapText('Transfer', within: NewEntryForm);
    await enterAmount(amount);
    await _enterName(name);
    await _choose('from', from);
    if (pocket == null) {
      await _choose('to', to);
    } else {
      await _choosePocket('to', to, pocket);
    }
    await _save();
  }

  Future<void> enterAmount(String amount) async {
    final field = find.descendant(
      of: _driver.inside(NewEntryForm, find.byType(AddAmountBlock)),
      matching: find.byType(TextField),
    );
    await _driver.type(field, amount);
  }

  Future<void> moveToPocket({
    required String account,
    required String pocket,
  }) => _choosePocket('account', account, pocket);

  Future<void> openEntry(String name) async {
    await _searchHistory(name);
    await _driver.tapLast(_row(name));
  }

  Future<void> updateEntry() =>
      _driver.tapText('Update entry', within: NewEntryForm);

  Future<void> binOpenEntry() =>
      _driver.tapKey('edit-entry-delete', within: NewEntryForm);

  Future<void> swipeAwayEntry(String entryID) async {
    await _navigation.openHistory();
    final row = _driver.inside(
      TransactionsScreen,
      find.byKey(ValueKey(entryID)),
    );
    await _driver.scrollTo(row);
    await _driver.swipeLeft(row);
    await _driver.confirmDelete();
  }

  Future<void> expectInSearch(String name) async {
    await _searchHistory(name);
    await expectListed(name);
  }

  Future<void> openCalendar() async {
    await _navigation.openHistory();
    await _driver.tapText('Calendar', within: TransactionsScreen);
  }

  Future<void> showList() =>
      _driver.tapText('List', within: TransactionsScreen);

  Future<void> previousMonth() => _tapArrow(Icons.chevron_left);

  Future<void> nextMonth() => _tapArrow(Icons.chevron_right);

  Future<void> expectMonth(String label) => expectListed(label);

  Future<void> expectListed(String text) => _driver.waitFor(_row(text));

  void expectNotListed(String text) => expect(_row(text), findsNothing);

  Future<void> openTrends() async {
    await _navigation.openHistory();
    await _driver.tapText('See more detail', within: TransactionsScreen);
  }

  Finder _row(String text) =>
      _driver.shownText(text, within: TransactionsScreen);

  Future<void> _tapArrow(IconData arrow) =>
      _driver.tap(_driver.inside(TransactionsScreen, find.byIcon(arrow)).first);

  Future<void> _searchHistory(String text) async {
    await _navigation.openHistory();
    final field = find.descendant(
      of: find.byType(HistorySearchField),
      matching: find.byType(TextField),
    );
    await _driver.type(field, text);
  }

  Future<void> _enterName(String name) =>
      _driver.type(_driver.keyed('new-entry-name', within: NewEntryForm), name);

  Future<void> _choose(String row, String option) async {
    await _driver.tapKey('new-entry-$row', within: NewEntryForm);
    await _driver.tapText(option);
  }

  Future<void> _choosePocket(String row, String account, String pocket) async {
    await _choose(row, account);
    await _driver.tapText(pocket);
  }

  Future<void> _save() => _driver.tapText('Save entry', within: NewEntryForm);
}
