import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/shell/open_rail.dart';
import 'package:spendwise/ui/transactions/entry/add_amount_block.dart';
import 'package:spendwise/ui/transactions/search/history_search_field.dart';

import '../settle.dart';

const _sidebar = ValueKey<String>('sidebar');
const _phoneBar = ValueKey<String>('phone-bar');
const _navigationKeys = <Key>[_sidebar, openRailKey, _phoneBar];
const _scrollStep = 200.0;
const _swipeDistance = 600.0;
const _revealAttempts = 10;
const _revealInterval = Duration(milliseconds: 100);

class AppRobot {
  new(this.tester);

  final WidgetTester tester;

  Future<void> tap(Finder finder) async {
    await _reveal(finder);
    await tester.tap(finder);
    await tester.settle();
  }

  Future<void> type(Finder field, String text) async {
    await tester.waitFor(field);
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.settle();
    await tester.enterText(field, text);
    await tester.settle();
  }

  Future<void> tapText(String text) => tapLast(find.text(text));

  Future<void> tapLast(Finder finder) async {
    await tester.waitFor(finder);
    await tap(finder.last);
  }

  Future<void> scrollTo(Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      _scrollStep,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.settle();
  }

  Finder get _navigation =>
      find.byWidgetPredicate((widget) => _navigationKeys.contains(widget.key));

  Future<void> open(String destination) =>
      tap(find.descendant(of: _navigation, matching: find.text(destination)));

  Future<void> searchHistory(String text) async {
    await open('History');
    final field = find.descendant(
      of: find.byType(HistorySearchField),
      matching: find.byType(TextField),
    );
    await type(field, text);
  }

  Finder shownText(String text) =>
      find.byWidgetPredicate((widget) => widget is Text && widget.data == text);

  Future<void> openAccounts() async {
    await open('Money');
    await tapText('Accounts');
  }

  Future<void> openBudgets() async {
    await open('Money');
    await tapText('Budgets');
  }

  Future<void> startEntry() {
    final desktop = find.byKey(_sidebar).evaluate().isNotEmpty;
    final label = desktop ? 'Add entry' : 'Add';
    return tap(find.descendant(of: _navigation, matching: find.text(label)));
  }

  Future<void> enterAmount(String amount) async {
    final field = find.descendant(
      of: find.byType(AddAmountBlock),
      matching: find.byType(TextField),
    );
    await type(field, amount);
  }

  Future<void> enterName(String name) =>
      type(find.byKey(const ValueKey('new-entry-name')), name);

  Future<void> choose(String row, String option) async {
    await tap(find.byKey(ValueKey('new-entry-$row')));
    await tapText(option);
  }

  Future<void> choosePocket(String row, String account, String pocket) async {
    await choose(row, account);
    await tapText(pocket);
  }

  Future<void> expandPockets(Account account) => tap(
    find.descendant(
      of: find.byKey(ValueKey('account-${account.id}')),
      matching: find.byTooltip('Expand pockets'),
    ),
  );

  Future<void> saveEntry() => tapText('Save entry');

  Future<void> tapButton(String label) =>
      tapLast(find.widgetWithText(FilledButton, label));

  Future<void> tapKey(String key) => tap(find.byKey(ValueKey(key)));

  Future<void> swipeLeft(Finder row) => _swipe(row, -_swipeDistance);

  Future<void> swipeRight(Finder row) => _swipe(row, _swipeDistance);

  Future<void> _swipe(Finder row, double distance) async {
    await _reveal(row);
    await tester.drag(row, Offset(distance, 0));
    await tester.settle();
  }

  Future<void> _reveal(Finder finder) async {
    await tester.waitFor(finder);
    for (var attempt = 0; attempt < _revealAttempts; attempt++) {
      await tester.ensureVisible(finder);
      await tester.settle();
      if (finder.hitTestable().evaluate().isNotEmpty) return;
      await tester.pump(_revealInterval);
    }
  }

  Future<void> openCategories() async {
    await open('Settings');
    await tapText('Categories');
  }

  Future<void> openPlans() async {
    await open('Money');
    await tapText('Plans');
  }

  Future<void> confirmDelete() => tapButton('Delete');

  Future<void> openRecycleBin() async {
    await open('Settings');
    await tapText('Recycle Bin');
  }

  Future<void> back() => tap(find.byTooltip('Back').last);

  Future<void> expectAccountBalance(Account account, Decimal balance) =>
      _expectRowBalance('account-${account.id}', balance);

  Future<void> expectPocketBalance(SubPocket pocket, Decimal balance) =>
      _expectRowBalance('pocket-${pocket.id}', balance);

  Future<void> _expectRowBalance(String key, Decimal balance) async {
    final row = find.byKey(ValueKey(key));
    final formatted = formatMoney(balance, symbol: false);
    await tester.waitFor(
      find.descendant(of: row, matching: find.text(formatted)),
    );
  }
}
