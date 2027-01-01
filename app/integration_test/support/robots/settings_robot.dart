import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/settings/category/category_form.dart';
import 'package:spendwise/ui/settings/category/category_list_screen.dart';
import 'package:spendwise/ui/settings/import_errors_sheet.dart';
import 'package:spendwise/ui/settings/recycle_bin/recycle_bin_screen.dart';
import 'package:spendwise/ui/settings/settings_root_screen.dart';

import '../flow_app.dart';
import '../screen_driver.dart';
import 'navigation_robot.dart';

class SettingsRobot {
  new(FlowApp app)
    : _driver = ScreenDriver(app.tester),
      _navigation = NavigationRobot(app);

  final ScreenDriver _driver;
  final NavigationRobot _navigation;

  Future<void> toggleScanStrip() async {
    await _navigation.openSettings();
    await _tapRow('Show scan/upload on new entry');
  }

  Future<void> expectScanStripOff() async {
    await _navigation.openSettings();
    final toggle = _driver.inside(SettingsScreen, find.byType(Switch));
    await _driver.scrollTo(toggle, within: SettingsScreen);
    expect(_driver.widgetOf<Switch>(toggle).value, isFalse);
  }

  Future<void> replaceFromMoneyManager() async {
    await _navigation.openSettings();
    await _tapRow('Import from Money Manager');
    await _driver.tapButton('Replace');
  }

  Future<void> acknowledgeImport() async {
    await _driver.waitFor(find.text('Import complete'));
    await _driver.tapButton('OK');
  }

  Future<void> expectImportFailure() => _driver.waitFor(
    _driver.shownText("Couldn't import", within: ImportErrorsSheet),
  );

  Future<void> addCategory(String name) async {
    await _openCategories();
    await _driver.tapText('Add category', within: CategoryListScreen);
    await _driver.typeInto('Name', name, within: CategoryForm);
    await _driver.tapButton('Save category', within: CategoryForm);
    await _driver.back(within: CategoryListScreen);
  }

  Future<void> binCategory(String categoryID) async {
    await _openCategories();
    final row = _driver.keyed(
      'category-$categoryID',
      within: CategoryListScreen,
    );
    await _driver.scrollTo(row, within: CategoryListScreen);
    await _driver.swipeLeft(row);
    await _driver.confirmDelete();
    await _driver.back(within: CategoryListScreen);
  }

  Future<void> expectCategory(String name) async {
    await _openCategories();
    await _driver.scrollTo(
      _driver.shownText(name, within: CategoryListScreen),
      within: CategoryListScreen,
    );
    await _driver.back(within: CategoryListScreen);
  }

  Future<void> openRecycleBin() async {
    await _navigation.openSettings();
    await _tapRow('Recycle Bin');
  }

  Future<void> restoreFromBin(String name) => _driver.swipeRight(_binned(name));

  Future<void> purgeFromBin(String name) async {
    await _driver.swipeLeft(_binned(name));
    await _driver.confirmDelete();
  }

  Future<void> leaveRecycleBin() => _driver.back(within: RecycleBinScreen);

  Future<void> openBinAndRestore(String name) async {
    await openRecycleBin();
    await restoreFromBin(name);
    await leaveRecycleBin();
  }

  Future<void> _tapRow(String label) =>
      _driver.scrollToAndTapText(label, within: SettingsScreen);

  Finder _binned(String name) =>
      _driver.shownText(name, within: RecycleBinScreen);

  Future<void> _openCategories() async {
    await _navigation.openSettings();
    await _tapRow('Categories');
  }
}
