import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/feedback/empty_state.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/lists/medallion_row.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/transactions/search/history_search_view_model.dart';
import 'package:spendwise/ui/transactions/search/history_search_view_state.dart';
import 'package:spendwise/ui/transactions/top_categories_section.dart';

// MARK: - Constants
const historySearchNoMatchesTitle = 'No matches';
const historySearchErrorMessage = "Couldn't load your search results";

const _emptyIcon = Icons.search_off;
const _rowIcon = Icons.receipt_long_outlined;
const _incomeLabel = 'Income';
const _expenseLabel = 'Expense';
const _trayTopGap = 10.0;
const _trayPadding = EdgeInsets.only(
  left: historyPageHorizontalInset,
  top: _trayTopGap,
  right: historyPageHorizontalInset,
);
const _totalsBottomGap = 6.0;
const _totalsGap = 12.0;
const _rowVerticalPadding = 7.0;
const _amountMaxWidth = 120.0;
const _skeletonLines = 4;

// MARK: - HistorySearchResults
class HistorySearchResults extends StatelessWidget {
  const HistorySearchResults({
    super.key,
    required this.query,
    required this.onOpenEntry,
  });

  final String query;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context) {
    final results = HistorySearchResultsSliver(
      query: query,
      onOpenEntry: onOpenEntry,
    );
    return CustomScrollView(slivers: [results]);
  }
}

// MARK: - HistorySearchResultsSliver
class HistorySearchResultsSliver extends ConsumerWidget {
  const HistorySearchResultsSliver({
    super.key,
    required this.query,
    required this.onOpenEntry,
  });

  final String query;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = historySearchViewModelProvider(query);
    final state = ref.watch(provider).value;
    final retry = ref.read(provider.notifier).retry;

    return switch (state) {
      null || SectionLoading() => const SliverToBoxAdapter(
        child: _SearchTray(child: LoadingSkeleton(lines: _skeletonLines)),
      ),
      SectionFailed() => SliverToBoxAdapter(
        child: _SearchTray(
          child: LoadErrorView.box(
            message: historySearchErrorMessage,
            onRetry: retry,
          ),
        ),
      ),
      SectionReady(value: final groups) when groups.isEmpty =>
        const SliverToBoxAdapter(
          child: EmptyState(
            icon: _emptyIcon,
            title: historySearchNoMatchesTitle,
          ),
        ),
      SectionReady(value: final groups) => SliverMainAxisGroup(
        slivers: [
          for (final group in groups)
            _MonthSliver(group: group, onOpenEntry: onOpenEntry),
        ],
      ),
    };
  }
}

// MARK: - Tray
class _SearchTray extends StatelessWidget {
  const _SearchTray({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: _trayPadding,
      child: Tray(child: child),
    );
  }
}

// MARK: - Month sliver
class _MonthSliver extends StatelessWidget {
  const _MonthSliver({required this.group, required this.onOpenEntry});

  final HistorySearchMonthGroup group;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context) {
    final rows = group.rows;
    final header = TrayHeader(
      title: group.monthLabel,
      trailing: _SignedAmount(value: group.net),
    );
    final totals = _Totals(income: group.income, expense: group.expense);
    final list = SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) => _SearchRow(
        row: rows[index],
        isLast: index == rows.length - 1,
        onOpenEntry: onOpenEntry,
      ),
    );
    final body = SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: header),
        SliverToBoxAdapter(child: totals),
        list,
      ],
    );
    final padded = SliverPadding(
      padding: const EdgeInsets.all(Tray.contentPadding),
      sliver: body,
    );
    final card = DecoratedSliver(
      decoration: Tray.decoration(context),
      sliver: padded,
    );
    return SliverPadding(padding: _trayPadding, sliver: card);
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({
    required this.row,
    required this.isLast,
    required this.onOpenEntry,
  });

  final HistorySearchRow row;
  final bool isLast;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context) {
    void open() => onOpenEntry(row.entryId);
    final content = InkWell(
      onTap: open,
      child: _SearchRowContent(row: row),
    );
    return _SearchRowFrame(isLast: isLast, child: content);
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.income, required this.expense});

  final Decimal income;
  final Decimal expense;

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    final incomeLabel = Text(_incomeLabel, style: style);
    final expenseLabel = Text(_expenseLabel, style: style);
    final incomeFigure = AmountText.formatted(
      text: formatSignedMoney(income, kind: AmountKind.income, symbol: false),
      kind: AmountKind.income,
    );
    final expenseFigure = AmountText.formatted(
      text: formatSignedMoney(expense, kind: AmountKind.expense, symbol: false),
      kind: AmountKind.expense,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: _totalsBottomGap),
      child: Wrap(
        spacing: _totalsGap,
        children: [incomeLabel, incomeFigure, expenseLabel, expenseFigure],
      ),
    );
  }
}

class _SignedAmount extends StatelessWidget {
  const _SignedAmount({required this.value});

  final Decimal value;

  @override
  Widget build(BuildContext context) {
    return AmountText.formatted(
      text: formatMoney(value, symbol: false),
      kind: amountKindOfSign(value),
    );
  }
}

// MARK: - Rows
class _SearchRowFrame extends StatelessWidget {
  const _SearchRowFrame({required this.isLast, required this.child});

  final bool isLast;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final divider = edgeSide(context.colors);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: _rowVerticalPadding),
      decoration: isLast
          ? null
          : BoxDecoration(border: Border(bottom: divider)),
      child: child,
    );
  }
}

class _SearchRowContent extends StatelessWidget {
  const _SearchRowContent({required this.row});

  final HistorySearchRow row;

  @override
  Widget build(BuildContext context) {
    final figure = AmountText.formatted(
      text: formatMoney(row.amount, symbol: false),
      kind: row.amountKind,
    );
    final guard = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _amountMaxWidth),
      child: FittedBox(fit: BoxFit.scaleDown, child: figure),
    );
    return MedallionRow(
      icon: _rowIcon,
      title: row.title,
      subtitle: row.caption,
      trailing: guard,
    );
  }
}
