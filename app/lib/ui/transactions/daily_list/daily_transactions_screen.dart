import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/feedback/async_value_view.dart';
import 'package:spendwise/ui/common/feedback/empty_state.dart';
import 'package:spendwise/ui/common/inputs/segmented_control.dart';
import 'package:spendwise/ui/common/lists/swipe_row.dart';
import 'package:spendwise/ui/common/navigation/page_header.dart';
import 'package:spendwise/ui/common/navigation/period_stepper.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';
import 'package:spendwise/ui/shell/shell_pane_host.dart';
import 'package:spendwise/ui/transactions/calendar/history_calendar_view.dart';
import 'package:spendwise/ui/transactions/calendar/history_money_calendar_card.dart';
import 'package:spendwise/ui/transactions/calendar/money_calendar_cells.dart';
import 'package:spendwise/ui/transactions/daily_list/day_header.dart';
import 'package:spendwise/ui/transactions/daily_list/day_sections.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_cell.dart';
import 'package:spendwise/ui/transactions/daily_list/transactions_summary.dart';
import 'package:spendwise/ui/transactions/history_content.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_section.dart';
import 'package:spendwise/ui/transactions/money_calendar_visibility.dart';
import 'package:spendwise/ui/transactions/search/history_search_field.dart';
import 'package:spendwise/ui/transactions/search/history_search_results.dart';
import 'package:spendwise/ui/transactions/transactions_flow.dart';
import 'package:spendwise/ui/transactions/top_categories_section.dart';
import 'package:spendwise/ui/transactions/transactions_view_model.dart';

const _headerHeightFactor = 2.0;
const _pageHorizontalInset = 14.0;
const _periodSummaryGap = 4.0;
const _summaryRegisterGap = 16.0;
const _previousMonthLabel = 'Previous month';
const _nextMonthLabel = 'Next month';
const _listSegmentLabel = 'List';
const _calendarSegmentLabel = 'Calendar';
const _segmentTopGap = 8.0;
const _searchTopGap = 8.0;
const _searchWideBottomGap = 8.0;
const _moneyCalendarTopGap = 10.0;
const _viewOptions = [
  SegmentedOption(value: HistoryView.list, label: _listSegmentLabel),
  SegmentedOption(value: HistoryView.calendar, label: _calendarSegmentLabel),
];

// MARK: - TransactionsScreen
class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({
    super.key,
    this.scope,
    this.onBackPressed,
    this.presentation = ShellPagePresentation.fullPage,
  });

  final TransactionsScope? scope;

  final VoidCallback? onBackPressed;

  final ShellPagePresentation presentation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(shellLayoutModeProvider);
    final async = ref.watch(transactionsViewModelProvider(scope));
    final viewModel = ref.read(transactionsViewModelProvider(scope).notifier);
    final wideComposition =
        presentation == ShellPagePresentation.fullPage &&
        (mode == ShellLayoutMode.open || mode == ShellLayoutMode.desktop);
    return AsyncValueView(
      value: async,
      onRetry: () => ref.invalidate(transactionsViewModelProvider(scope)),
      fullPage: true,
      data: (state) => _TransactionsScreenBody(
        state: state,
        viewModel: viewModel,
        onBackPressed: onBackPressed,
        showsHistoryCards: scope == null,
        wideComposition: wideComposition,
        mode: mode,
        presentation: presentation,
      ),
    );
  }
}

// MARK: - TransactionsScreenBody
class _TransactionsScreenBody extends StatelessWidget {
  const _TransactionsScreenBody({
    required this.state,
    required this.viewModel,
    required this.showsHistoryCards,
    required this.wideComposition,
    required this.mode,
    required this.presentation,
    this.onBackPressed,
  });

  final TransactionsViewState state;
  final TransactionsViewModel viewModel;
  final VoidCallback? onBackPressed;
  final bool showsHistoryCards;
  final bool wideComposition;
  final ShellLayoutMode mode;
  final ShellPagePresentation presentation;

  @override
  Widget build(BuildContext context) {
    final showsMoneyCalendarCard = showsMoneyCalendar(
      mode: mode,
      presentation: presentation,
      content: historyContentFor(state.view, state.query),
      scoped: !showsHistoryCards,
    );
    final leading = showsHistoryCards
        ? _HistoryLeading(
            state: state,
            viewModel: viewModel,
            showsMoneyCalendarCard: showsMoneyCalendarCard,
          )
        : null;
    final content = _HistoryContentSwitch(
      state: state,
      viewModel: viewModel,
      leading: leading,
      showsViewSwitch: showsHistoryCards,
    );
    final searchField = showsHistoryCards
        ? HistorySearchField(query: state.query, onChanged: viewModel.setQuery)
        : null;
    final searchBelowSummary =
        mode == ShellLayoutMode.open || mode == ShellLayoutMode.desktop;
    final phoneSearch = searchBelowSummary ? null : searchField;
    final wideSearch = searchBelowSummary ? searchField : null;
    final header = _TransactionsHeader(
      title: state.title,
      selectedDate: state.selectedDate,
      view: showsHistoryCards ? state.view : null,
      search: phoneSearch,
      stepperEnabled: stepperEnabled(state.query),
      viewModel: viewModel,
      onBackPressed: onBackPressed,
    );
    final summary = TransactionsSummary(
      net: state.total,
      expenses: state.expenses,
      income: state.income,
      wideComposition: wideComposition,
      bottomSpacing: _summaryRegisterGap,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _TransactionsReadyLayout(
          header: header,
          summary: summary,
          trailingSearch: wideSearch,
          content: content,
        ),
      ),
    );
  }
}

class _TransactionsReadyLayout extends StatelessWidget {
  const _TransactionsReadyLayout({
    required this.header,
    required this.summary,
    required this.content,
    this.trailingSearch,
  });

  final Widget header;
  final Widget summary;
  final Widget content;
  final Widget? trailingSearch;

  @override
  Widget build(BuildContext context) {
    final search = trailingSearch;
    final paddedSearch = search == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(
              _pageHorizontalInset,
              0,
              _pageHorizontalInset,
              _searchWideBottomGap,
            ),
            child: search,
          );
    final headerContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: [header, summary, ?paddedSearch],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final headerMaxHeight = constraints.maxHeight / _headerHeightFactor;
        final headerConstraints = BoxConstraints(maxHeight: headerMaxHeight);
        final headerSliver = SliverToBoxAdapter(child: headerContent);
        final headerScrollView = CustomScrollView(
          primary: false,
          shrinkWrap: true,
          slivers: [headerSliver],
        );
        final constrainedHeader = ConstrainedBox(
          constraints: headerConstraints,
          child: headerScrollView,
        );
        final expandedContent = Expanded(child: content);
        final children = [constrainedHeader, expandedContent];
        return Column(children: children);
      },
    );
  }
}

class _TransactionsHeader extends StatelessWidget {
  const _TransactionsHeader({
    required this.title,
    required this.selectedDate,
    required this.viewModel,
    required this.stepperEnabled,
    this.view,
    this.search,
    this.onBackPressed,
  });

  final String title;
  final DateTime selectedDate;
  final HistoryView? view;
  final Widget? search;
  final bool stepperEnabled;
  final TransactionsViewModel viewModel;
  final VoidCallback? onBackPressed;

  @override
  Widget build(BuildContext context) {
    final heading = PageHeader(title: title, onBack: onBackPressed);
    final period = _PeriodRow(
      selectedDate: selectedDate,
      onPrevious: viewModel.previousMonth,
      onNext: viewModel.nextMonth,
      stepperEnabled: stepperEnabled,
    );

    final paddedPeriod = Padding(
      padding: const EdgeInsets.symmetric(horizontal: _pageHorizontalInset),
      child: period,
    );
    final currentView = view;
    final viewSegment = currentView == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(
              _pageHorizontalInset,
              _segmentTopGap,
              _pageHorizontalInset,
              0,
            ),
            child: SegmentedControl<HistoryView>(
              options: _viewOptions,
              value: currentView,
              onChanged: viewModel.showView,
            ),
          );
    final currentSearch = search;
    final paddedSearch = currentSearch == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(
              _pageHorizontalInset,
              _searchTopGap,
              _pageHorizontalInset,
              0,
            ),
            child: currentSearch,
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading,
        paddedPeriod,
        ?viewSegment,
        ?paddedSearch,
        SizedBox(height: _periodSummaryGap),
      ],
    );
  }
}

class _PeriodRow extends StatelessWidget {
  const _PeriodRow({
    required this.selectedDate,
    required this.onPrevious,
    required this.onNext,
    required this.stepperEnabled,
  });

  final DateTime selectedDate;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool stepperEnabled;

  @override
  Widget build(BuildContext context) {
    return PeriodStepper(
      label: formatMonthLabel(selectedDate),
      previousLabel: _previousMonthLabel,
      nextLabel: _nextMonthLabel,
      onPrevious: onPrevious,
      onNext: onNext,
      previousEnabled: stepperEnabled,
      nextEnabled: stepperEnabled,
    );
  }
}

// MARK: - HistoryLeading
class _HistoryLeading extends StatelessWidget {
  const _HistoryLeading({
    required this.state,
    required this.viewModel,
    required this.showsMoneyCalendarCard,
  });

  final TransactionsViewState state;
  final TransactionsViewModel viewModel;
  final bool showsMoneyCalendarCard;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        HistoryTopCategoriesSection(
          selectedDate: state.selectedDate,
          onOpenTrends: viewModel.requestTrends,
        ),
        if (showsMoneyCalendarCard) _MoneyCalendarSlot(state: state),
        HistoryMonthTilesSection(
          selectedDate: state.selectedDate,
          onOpenEntry: viewModel.openEntry,
        ),
      ],
    );
  }
}

// MARK: - MoneyCalendarSlot
class _MoneyCalendarSlot extends ConsumerWidget {
  const _MoneyCalendarSlot({required this.state});

  final TransactionsViewState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = startOfMonthUtc(state.selectedDate);
    final cells = moneyCalendarCells(
      state.daySections,
      month,
      ref.watch(todayProvider),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        historyPageHorizontalInset,
        _moneyCalendarTopGap,
        historyPageHorizontalInset,
        0,
      ),
      child: HistoryMoneyCalendarCard(
        month: month,
        cells: cells,
        spent: state.expenses,
        income: state.income,
        net: state.total,
      ),
    );
  }
}

// MARK: - HistoryContentSwitch
class _HistoryContentSwitch extends StatelessWidget {
  const _HistoryContentSwitch({
    required this.state,
    required this.viewModel,
    required this.showsViewSwitch,
    this.leading,
  });

  final TransactionsViewState state;
  final TransactionsViewModel viewModel;
  final bool showsViewSwitch;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final list = _DailyContent(
      state: state,
      viewModel: viewModel,
      leading: leading,
    );
    if (!showsViewSwitch) return list;
    final content = historyContentFor(state.view, state.query);
    return switch (content) {
      HistoryContent.list => list,
      HistoryContent.search => HistorySearchResults(
        query: state.query.trim(),
        onOpenEntry: viewModel.openEntry,
      ),
      HistoryContent.calendar => SingleChildScrollView(
        child: HistoryCalendarView(
          month: state.selectedDate,
          selectedDay: state.selectedDay,
          daySections: state.daySections,
          onSelectDay: viewModel.selectDay,
          onOpenEntry: viewModel.openEntry,
        ),
      ),
    };
  }
}

// MARK: - DailyContent
class _DailyContent extends StatelessWidget {
  const _DailyContent({
    required this.state,
    required this.viewModel,
    this.leading,
  });

  final TransactionsViewState state;
  final TransactionsViewModel viewModel;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final sections = state.daySections;
    final leadingItem = leading;
    if (sections.isEmpty && leadingItem == null) return const _NoTransactions();

    final slivers = <Widget>[];
    if (leadingItem != null) {
      final gap = Padding(
        padding: const EdgeInsets.only(bottom: _registerDayGap),
        child: leadingItem,
      );
      slivers.add(SliverToBoxAdapter(child: gap));
    }
    if (sections.isEmpty) {
      const empty = SliverFillRemaining(
        hasScrollBody: false,
        child: _NoTransactions(),
      );
      slivers.add(empty);
    }
    slivers.addAll(_daySlivers(context, sections));

    return CustomScrollView(slivers: slivers);
  }

  List<Widget> _daySlivers(BuildContext context, List<DaySection> sections) {
    final textScaler = MediaQuery.textScalerOf(context);
    final slivers = <Widget>[];
    for (var index = 0; index < sections.length; index++) {
      if (index > 0) {
        const gap = SizedBox(height: _registerDayGap);
        slivers.add(const SliverToBoxAdapter(child: gap));
      }
      final section = sections[index];
      final dayHeader = SliverPersistentHeader(
        pinned: true,
        delegate: DayHeaderDelegate(
          day: section.date,
          net: section.income - section.expenses,
          registerStyle: true,
          textScaler: textScaler,
        ),
      );
      final entries = _DaySliverList(section: section, viewModel: viewModel);
      slivers.add(SliverMainAxisGroup(slivers: [dayHeader, entries]));
    }
    return slivers;
  }
}

const _registerDayGap = 10.0;

// MARK: - DaySliverList
class _DaySliverList extends StatelessWidget {
  const _DaySliverList({required this.section, required this.viewModel});

  final DaySection section;
  final TransactionsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: section.rows.length,
      itemBuilder: (context, index) {
        final row = section.rows[index];
        final cell = TransactionCell.register(
          row: row,
          onTap: () => viewModel.openEntry(row.id),
          isLastInDay: index == section.rows.length - 1,
        );

        return SwipeRow(
          itemKey: ValueKey(row.id),
          itemName: row.title,
          onDeleted: () => viewModel.deleteEntry(row.id),
          child: cell,
        );
      },
    );
  }
}

class _NoTransactions extends StatelessWidget {
  const _NoTransactions();

  static const _icon = Icons.inbox_outlined;
  static const _title = 'No transactions';

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: EmptyState(icon: _icon, title: _title),
    );
  }
}
