import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/budgets/budget_amount_input.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_screen.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_limit_edit_sheet.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_form.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_list_view.dart';
import 'package:spendwise/ui/format/money_format.dart';

import '../flow_app.dart';
import '../screen_driver.dart';
import 'navigation_robot.dart';

const _maxDigits = 6;

class BudgetsRobot {
  new(FlowApp app)
    : _driver = ScreenDriver(app.tester),
      _navigation = NavigationRobot(app);

  final ScreenDriver _driver;
  final NavigationRobot _navigation;

  Future<void> addBudget({
    required String category,
    required Decimal limit,
  }) async {
    await _navigation.openBudgets();
    await _driver.tapText('Add budget', within: BudgetsRoot);
    await _driver.tapText('Category', within: BudgetForm);
    await _driver.tapText(category);
    await _enterLimit(BudgetForm, limit);
    await _driver.tapButton('Save budget', within: BudgetForm);
  }

  Future<void> changeLimit({
    required Decimal spent,
    required Decimal from,
    required Decimal to,
  }) async {
    await _openEditor(spent, from);
    await _driver.tapText('Change limit');
    await _enterLimit(BudgetLimitEditSheet, to);
    await _driver.tapButton('Save', within: BudgetLimitEditSheet);
    await _leaveDetail();
  }

  Future<void> deleteBudget({
    required Decimal spent,
    required Decimal limit,
  }) async {
    await _openEditor(spent, limit);
    await _driver.tapText('Delete budget');
    await _driver.confirmDelete();
  }

  Future<void> expectBudget({
    required Decimal spent,
    required Decimal limit,
  }) async {
    await _navigation.openBudgets();
    await _driver.waitFor(_amounts(spent, limit));
  }

  Future<void> expectNoBudgets() async {
    await _navigation.openBudgets();
    await _driver.waitFor(
      _driver.shownText('Give your spending a limit', within: BudgetsRoot),
    );
  }

  Finder _amounts(Decimal spent, Decimal limit) {
    final amounts = '${formatMoney(spent)} of ${formatMoney(limit)}';
    return _driver.inside(BudgetsRoot, find.text(amounts));
  }

  Future<void> _openEditor(Decimal spent, Decimal limit) async {
    await _navigation.openBudgets();
    await _driver.tapLast(_amounts(spent, limit));
    final tooltip = _driver.inside(BudgetDetailScreen, find.byTooltip('Edit'));
    final target = tooltip.evaluate().isEmpty ? find.text('Edit') : tooltip;
    await _driver.tapLast(target);
  }

  Future<void> _leaveDetail() async {
    final back = _driver.inside(BudgetDetailScreen, find.byTooltip('Back'));
    if (back.evaluate().isEmpty) return;
    await _driver.back(within: BudgetDetailScreen);
  }

  Future<void> _enterLimit(Type form, Decimal limit) async {
    final input = _driver.inside(form, find.byType(BudgetAmountInput));
    await _driver.waitFor(input);
    final pad = _driver.inside(form, find.byType(BudgetAmountPad));
    if (pad.evaluate().isEmpty) {
      final field = find.descendant(
        of: input,
        matching: find.byType(TextField),
      );
      await _driver.type(field, '$limit');
    } else {
      await _tapDigits(pad, '$limit');
    }
  }

  Future<void> _tapDigits(Finder pad, String limit) async {
    final backspace = find.descendant(
      of: pad,
      matching: find.byIcon(Icons.backspace_outlined),
    );
    for (var i = 0; i < _maxDigits; i++) {
      await _driver.tap(backspace);
    }
    for (final digit in limit.split('')) {
      await _driver.tap(find.descendant(of: pad, matching: find.text(digit)));
    }
  }
}
