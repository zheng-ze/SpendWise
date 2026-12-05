import 'package:flutter/material.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

class BudgetAllowanceText extends StatelessWidget {
  const BudgetAllowanceText({super.key, required this.note});

  final BudgetAllowanceNote note;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = note.over ? colors.expense : colors.subtext;
    return Text(
      note.text,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
    );
  }
}
