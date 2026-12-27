import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/accounts/account_form/account_form.dart';
import 'package:spendwise/ui/accounts/accounts_flow.dart';
import 'package:spendwise/ui/accounts/accounts_screen.dart';
import 'package:spendwise/ui/accounts/source_edit/source_edit_form.dart';
import 'package:spendwise/ui/common/lists/item_list_view.dart';
import 'package:spendwise/ui/format/money_format.dart';

import '../flow_app.dart';
import '../screen_driver.dart';
import 'navigation_robot.dart';

class AccountsRobot {
  new(FlowApp app)
    : _driver = ScreenDriver(app.tester),
      _navigation = NavigationRobot(app);

  final ScreenDriver _driver;
  final NavigationRobot _navigation;

  Future<void> open() => _navigation.openAccounts();

  Future<void> addAccount({
    required String name,
    required String openingBalance,
  }) async {
    await _startAdding();
    await _driver.typeInto('Name', name, within: AccountForm);
    await _driver.typeInto(
      'Opening balance',
      openingBalance,
      within: AccountForm,
    );
    await _driver.tapButton('Save', within: AccountForm);
  }

  Future<void> addPocket({required String name, required String parent}) async {
    await _startAdding();
    await _driver.tapText('Subpocket', within: AccountForm);
    await _driver.typeInto('Name', name, within: AccountForm);
    await _driver.tapText('Select', within: AccountForm);
    await _driver.tapText(parent);
    await _driver.tapButton('Save', within: AccountForm);
  }

  Future<void> changeBalance(Account account, Decimal balance) async {
    await _openAt(account);
    await _driver.swipeRight(_accountRow(account));
    await _driver.waitFor(
      _driver.shownText('Edit Account', within: SourceEditForm),
    );
    await _driver.typeInto('Balance', '$balance', within: SourceEditForm);
    await _driver.tapButton('Save', within: SourceEditForm);
  }

  Future<void> binAccount(Account account) async {
    await _openAt(account);
    await _driver.swipeLeft(_accountRow(account));
    await _driver.confirmDelete();
  }

  Future<void> binPocket(Account account, SubPocket pocket) async {
    await _openAt(account);
    await expandPockets(account);
    await _scrollTo(_pocketRow(pocket));
    await _driver.swipeLeft(_pocketRow(pocket));
    await _driver.confirmDelete();
  }

  Future<void> expandPockets(Account account) => _driver.tap(
    find.descendant(
      of: _accountRow(account),
      matching: find.byTooltip('Expand pockets'),
    ),
  );

  Future<void> openAndExpectBalance(Account account, Decimal balance) async {
    await open();
    await expectBalance(account, balance);
  }

  Future<void> expectBalance(Account account, Decimal balance) =>
      _expectRowBalance(_accountRow(account), balance);

  Future<void> expectPocketBalance(SubPocket pocket, Decimal balance) =>
      _expectRowBalance(_pocketRow(pocket), balance);

  Future<void> expectNetWorth(Decimal netWorth) => _driver.waitFor(
    _driver.inside(AccountsScreen, find.text(formatSignedMoney(netWorth))),
  );

  Future<void> _startAdding() async {
    await open();
    await _driver.tap(
      _driver.inside(AccountsFlow, find.byTooltip('Add account')),
    );
  }

  Future<void> _openAt(Account account) async {
    await open();
    await _scrollTo(_accountRow(account));
  }

  Future<void> _scrollTo(Finder row) =>
      _driver.scrollTo(row, within: AccountsScreen, list: ItemListView);

  Finder _accountRow(Account account) =>
      _driver.keyed('account-${account.id}', within: AccountsScreen);

  Finder _pocketRow(SubPocket pocket) =>
      _driver.keyed('pocket-${pocket.id}', within: AccountsScreen);

  Future<void> _expectRowBalance(Finder row, Decimal balance) async {
    await _scrollTo(row);
    final formatted = formatMoney(balance, symbol: false);
    await _driver.waitFor(
      find.descendant(of: row, matching: find.text(formatted)),
    );
  }
}
