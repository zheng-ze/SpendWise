import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_card.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

// MARK: - Tray

class BudgetWatchTray extends ConsumerWidget {
  const BudgetWatchTray({
    super.key,
    required this.budgetWatch,
    required this.viewModel,
  });

  final SectionState<OverviewBudgetWatch> budgetWatch;
  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chartColours = ref.watch(
      displayPreferencesProvider.select((value) => value.chartColours),
    );
    final content = switch (budgetWatch) {
      SectionFailed() => OverviewLoadError(
        message: overviewBudgetWatchErrorTitle,
        onRetry: viewModel.retryReads,
      ),
      SectionLoading() => const LoadingSkeleton(),
      SectionReady(:final value) when value.cards.isEmpty => BudgetWatchEmpty(
        onAdd: viewModel.requestBudgets,
      ),
      SectionReady(:final value) => BudgetWatchRows(
        rows: value.cards,
        headline: value.headline,
        chartColours: chartColours,
        viewModel: viewModel,
      ),
    };
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(title: overviewBudgetWatchTitle, child: content),
    );
  }
}

// MARK: - Empty

class BudgetWatchEmpty extends StatelessWidget {
  const BudgetWatchEmpty({super.key, required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OverviewEmptyCopy(overviewBudgetWatchEmpty),
        OverviewLinkAction(label: overviewBudgetWatchAddLink, onPressed: onAdd),
      ],
    );
  }
}

// MARK: - Rows

class BudgetWatchRows extends StatelessWidget {
  const BudgetWatchRows({
    super.key,
    required this.rows,
    required this.headline,
    required this.chartColours,
    required this.viewModel,
  });

  final List<BudgetListCard> rows;
  final String? headline;
  final ChartColours chartColours;
  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final cards = [
      for (final (index, row) in rows.indexed)
        BudgetWatchRow(
          row: row,
          index: index,
          isLast: index == rows.length - 1,
          chartColours: chartColours,
          onTap: () => viewModel.openBudget(row.id),
        ),
    ];
    final link = OverviewLinkAction(
      label: overviewBudgetWatchViewLink,
      onPressed: viewModel.requestBudgets,
    );
    final headline = this.headline;
    final headlineLine = [
      if (headline != null) ...[
        OverviewEmptyCopy(headline),
        const SizedBox(height: overviewBudgetWatchHeadlineGap),
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [...headlineLine, ...cards, link],
    );
  }
}

class BudgetWatchRow extends StatelessWidget {
  const BudgetWatchRow({
    super.key,
    required this.row,
    required this.index,
    required this.isLast,
    required this.chartColours,
    required this.onTap,
  });

  final BudgetListCard row;
  final int index;
  final bool isLast;
  final ChartColours chartColours;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OverviewRowFrame(
      isLast: isLast,
      child: BudgetCard(
        key: ValueKey('budget-${row.id}'),
        savedHex: row.savedHex,
        rank: index,
        chartColours: chartColours,
        name: row.name,
        amounts: row.amounts,
        status: row.status,
        marks: row.marks,
        overLimit: row.overLimit,
        allowance: row.allowance,
        forecast: row.forecast,
        density: BudgetCardDensity.compact,
        onTap: onTap,
      ),
    );
  }
}
