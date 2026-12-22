import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/inputs/segmented_control.dart';
import 'package:spendwise/ui/common/navigation/period_stepper.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';

const _expenseLabel = 'Expense';
const _incomeLabel = 'Income';
const _monthLabel = 'Month by month';
const _yearLabel = 'Year by year';
const _controlGap = 10.0;

class TrendsKindControl extends StatelessWidget {
  const new({required this.value, required this.onChanged, super.key});

  final CategoryKind value;
  final ValueChanged<CategoryKind> onChanged;

  @override
  Widget build(BuildContext context) {
    const options = [
      SegmentedOption(value: CategoryKind.expense, label: _expenseLabel),
      SegmentedOption(value: CategoryKind.income, label: _incomeLabel),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: _controlGap),
      child: SegmentedControl<CategoryKind>(
        options: options,
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class TrendsModeControl extends StatelessWidget {
  const new({required this.value, required this.onChanged, super.key});

  final AnalysisPeriodMode value;
  final ValueChanged<AnalysisPeriodMode> onChanged;

  @override
  Widget build(BuildContext context) {
    const options = [
      SegmentedOption(value: AnalysisPeriodMode.month, label: _monthLabel),
      SegmentedOption(value: AnalysisPeriodMode.year, label: _yearLabel),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: _controlGap),
      child: SegmentedControl<AnalysisPeriodMode>(
        options: options,
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class TrendsPeriodRowView extends StatelessWidget {
  const new({
    required this.period,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final TrendsPeriodRow period;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  static const _verticalMargin = EdgeInsets.only(top: 2, bottom: 4);

  @override
  Widget build(BuildContext context) {
    final stepper = PeriodStepper(
      label: period.rangeLabel,
      previousEnabled: period.previousEnabled,
      nextEnabled: period.nextEnabled,
      onPrevious: onPrevious,
      onNext: onNext,
    );
    return Padding(padding: _verticalMargin, child: stepper);
  }
}
