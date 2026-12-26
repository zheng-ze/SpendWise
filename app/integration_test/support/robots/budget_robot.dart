import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/budgets/budget_amount_input.dart';
import 'package:spendwise/ui/format/money_format.dart';

import '../settle.dart';
import 'app_robot.dart';

const _maxDigits = 6;

String budgetAmounts(Decimal spent, Decimal limit) =>
    '${formatMoney(spent)} of ${formatMoney(limit)}';

extension BudgetRobot on AppRobot {
  Future<void> enterLimit(String limit) async {
    await tester.waitFor(find.byType(BudgetAmountInput));
    final pad = find.byType(BudgetAmountPad);
    if (pad.evaluate().isEmpty) {
      final field = find.descendant(
        of: find.byType(BudgetAmountInput),
        matching: find.byType(TextField),
      );
      await type(field, limit);
    } else {
      await _tapDigits(pad, limit);
    }
  }

  Future<void> _tapDigits(Finder pad, String limit) async {
    final backspace = find.descendant(
      of: pad,
      matching: find.byIcon(Icons.backspace_outlined),
    );
    for (var i = 0; i < _maxDigits; i++) {
      await tap(backspace);
    }
    for (final digit in limit.split('')) {
      await tap(find.descendant(of: pad, matching: find.text(digit)));
    }
  }

  Future<void> openBudgetEditor(String amounts) async {
    await openBudgets();
    await tapText(amounts);
    final tooltip = find.byTooltip('Edit');
    final target = tooltip.evaluate().isEmpty ? find.text('Edit') : tooltip;
    await tapLast(target);
  }

  Future<void> leaveDetail() async {
    if (find.byTooltip('Back').evaluate().isEmpty) return;
    await back();
  }
}
