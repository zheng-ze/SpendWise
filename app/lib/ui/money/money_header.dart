import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/accounts/accounts_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';
import 'package:spendwise/ui/common/inputs/month_year_selector.dart';
import 'package:spendwise/ui/common/inputs/segmented_control.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/shell/shell_pane_host.dart';
import 'package:spendwise/ui/strings/app_strings.dart';

const _headerRowMinHeight = 48.0;
const _headerPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 8);
const _segmentPadding = EdgeInsets.symmetric(horizontal: 16);
const List<SegmentedOption<MoneySegment>> _options = [
  SegmentedOption(value: MoneySegment.budgets, label: 'Budgets'),
  SegmentedOption(value: MoneySegment.accounts, label: 'Accounts'),
  SegmentedOption(value: MoneySegment.plans, label: 'Plans'),
];

class MoneyHeader extends ConsumerWidget {
  const new({required this.segment, required this.presentation, super.key});

  final MoneySegment segment;
  final ShellPagePresentation presentation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = Expanded(
      child: Text(
        moneyHeaderTitle,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
    );
    final row = Row(
      children: [
        title,
        _MoneyAction(segment: segment),
      ],
    );
    final titleRow = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _headerRowMinHeight),
      child: row,
    );
    final header = Padding(padding: _headerPadding, child: titleRow);
    final control = SegmentedControl(
      options: _options,
      value: segment,
      small: presentation == ShellPagePresentation.singleColumn,
      onChanged: (value) =>
          ref.read(moneySegmentProvider.notifier).value = value,
    );
    return Column(
      children: [
        header,
        Padding(padding: _segmentPadding, child: control),
        if (segment == MoneySegment.budgets) const _BudgetsMonthSelector(),
      ],
    );
  }
}

class _BudgetsMonthSelector extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MonthYearSelector(
      value: ref.watch(budgetsMonthProvider),
      step: MonthYearStep.month,
      onChanged: (value) =>
          ref.read(budgetsMonthChoiceProvider.notifier).value = value,
    );
  }
}

class _MoneyAction extends ConsumerWidget {
  const new({required this.segment});

  final MoneySegment segment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (segment != MoneySegment.accounts) return const SizedBox.shrink();
    return IconButton(
      tooltip: 'Add account',
      icon: const Icon(Icons.add),
      onPressed: () =>
          ref.read(accountsViewModelProvider.notifier).requestNewAccount(),
    );
  }
}
