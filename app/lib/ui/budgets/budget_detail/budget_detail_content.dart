import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_counted_entry_list.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_chart.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_presentation.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/feedback/empty_state.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/inputs/month_year_selector.dart';
import 'package:spendwise/ui/common/layout/amount_header.dart';
import 'package:spendwise/ui/common/lists/section_label.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const _contentPadding = EdgeInsets.all(12);
const _sectionGap = 10.0;
const _progressGap = 10.0;
const _progressHeight = 7.0;
const _progressRadius = 4.0;
const _chartGap = 8.0;
const _entriesLabelPadding = EdgeInsetsDirectional.fromSTEB(4, 16, 4, 8);
const _entriesSuffix = ' Entries';
const IconData _emptyIcon = Icons.receipt_long_outlined;
const _failureTitle = "Couldn't load this budget";
const _failureGap = 8.0;

class BudgetDetailContent extends StatelessWidget {
  const new({
    required this.viewState,
    required this.viewModel,
    required this.onEntryOpened,
    super.key,
  });

  final BudgetDetailViewState viewState;
  final BudgetDetailViewModel viewModel;
  final EntryOpener onEntryOpened;

  @override
  Widget build(BuildContext context) {
    final presentation = budgetDetailPresentation(viewState);
    if (presentation.body == BudgetDetailBody.deleted) {
      return const SizedBox.shrink();
    }

    final failure = presentation.failure;
    final projection = viewState.projection;
    final summary = presentation.summary;
    final failureTray = failure == null
        ? null
        : LoadErrorView(
            error: failure,
            title: _failureTitle,
            onRetry: viewModel.retry,
            padding: EdgeInsets.zero,
          );

    final Widget body;
    if (projection != null && summary != null) {
      body = _PopulatedContent(
        viewState: viewState,
        projection: projection,
        summary: summary,
        presentation: presentation,
        viewModel: viewModel,
        onEntryOpened: onEntryOpened,
      );
    } else if (presentation.body == BudgetDetailBody.skeleton) {
      body = const LoadingTrays();
    } else {
      body = const SizedBox.shrink();
    }

    return Padding(
      padding: _contentPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (failureTray != null) ...[
            failureTray,
            const SizedBox(height: _failureGap),
          ],
          body,
        ],
      ),
    );
  }
}

class _PopulatedContent extends StatelessWidget {
  const new({
    required this.viewState,
    required this.projection,
    required this.summary,
    required this.presentation,
    required this.viewModel,
    required this.onEntryOpened,
  });

  final BudgetDetailViewState viewState;
  final BudgetDetailProjection projection;
  final BudgetDetailSummaryValues summary;
  final BudgetDetailPresentation presentation;
  final BudgetDetailViewModel viewModel;
  final EntryOpener onEntryOpened;

  @override
  Widget build(BuildContext context) {
    final summaryTray = _SummaryTray(summary: summary);
    final chartTray = _ChartTray(
      viewState: viewState,
      projection: projection,
      viewModel: viewModel,
    );
    final entries = _EntriesSection(
      viewState: viewState,
      emptyCopy: presentation.emptyCopy,
      onEntryOpened: onEntryOpened,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        summaryTray,
        const SizedBox(height: _sectionGap),
        chartTray,
        const SizedBox(height: _sectionGap),
        entries,
      ],
    );
  }
}

class _SummaryTray extends StatelessWidget {
  const new({required this.summary});

  final BudgetDetailSummaryValues summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final amountColor = summary.overLimit
        ? AmountStyle.of(context, kind: AmountKind.expense).color
        : Theme.of(context).colorScheme.onSurface;
    final header = AmountHeader(
      caption: '${formatMoney(summary.spent)} of ${formatMoney(summary.limit)}',
      amount: summary.remaining,
      amountColor: amountColor,
    );
    final progress = LinearProgressIndicator(
      value: summary.progress,
      minHeight: _progressHeight,
      borderRadius: BorderRadius.circular(_progressRadius),
      color: summary.overLimit ? colors.error : colors.action,
      backgroundColor: colors.tint,
    );

    return Tray(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: _progressGap),
          progress,
        ],
      ),
    );
  }
}

class _ChartTray extends StatelessWidget {
  const new({
    required this.viewState,
    required this.projection,
    required this.viewModel,
  });

  final BudgetDetailViewState viewState;
  final BudgetDetailProjection projection;
  final BudgetDetailViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final selector = Center(
      child: MonthYearSelector(
        value: viewState.displayedYear,
        step: MonthYearStep.year,
        onChanged: viewModel.changeYear,
      ),
    );
    final chart = BudgetDetailChart(
      months: projection.months,
      slots: budgetMonthBarSlots(projection.slots),
      limit: projection.limit,
      maxY: projection.chartMaxYValue,
      selectedMonth: viewState.selectedMonth,
      onSelectMonth: viewModel.selectMonth,
    );

    return Tray(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          selector,
          const SizedBox(height: _chartGap),
          chart,
        ],
      ),
    );
  }
}

class _EntriesSection extends StatelessWidget {
  const new({
    required this.viewState,
    required this.emptyCopy,
    required this.onEntryOpened,
  });

  final BudgetDetailViewState viewState;
  final BudgetDetailEmptyCopy? emptyCopy;
  final EntryOpener onEntryOpened;

  @override
  Widget build(BuildContext context) {
    final copy = emptyCopy;
    final label = SectionLabel(
      '${formatMonthLabel(viewState.selectedMonth)}$_entriesSuffix',
      padding: _entriesLabelPadding,
    );
    final Widget content = copy == null
        ? BudgetCountedEntryList(
            onDeleteEntry: viewState.deleteEntry,
            onEntryOpened: onEntryOpened,
            state: viewState.ledgerState,
            counted: viewState.countedEntries,
          )
        : EmptyState(icon: _emptyIcon, title: copy.title, body: copy.body);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [label, content],
    );
  }
}
