import 'package:flutter/material.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_allowance_text.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_forecast_track.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';

class BudgetStatusLine extends StatelessWidget {
  const BudgetStatusLine({super.key, this.forecast, this.allowance});

  final BudgetRowForecast? forecast;
  final BudgetAllowanceNote? allowance;

  static const _spacing = 6.0;
  static const _runSpacing = 2.0;

  @override
  Widget build(BuildContext context) {
    final rowForecast = forecast;
    final note = allowance;
    final chip = rowForecast == null
        ? null
        : BudgetForecastChip(
            text: rowForecast.chip,
            over: rowForecast.chipOver,
          );
    final allowanceText = note == null ? null : BudgetAllowanceText(note: note);
    final children = [?chip, ?allowanceText];
    if (children.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: _spacing,
      runSpacing: _runSpacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }
}
