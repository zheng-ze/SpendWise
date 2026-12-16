import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/common/charts/share_bar.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/lists/icon_medallion.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/chart_value.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/transactions/top_categories_view_model.dart';
import 'package:spendwise/ui/transactions/top_categories_view_state.dart';
import 'package:spendwise/ui/transactions/transactions_view_model.dart';
import 'package:spendwise/ui/transactions/trends_detail_action.dart';

// MARK: - Constants
const historyTopCategoriesTitle = 'Top categories';
const historyTopCategoriesErrorMessage = "Couldn't load your top categories";

const historyPageHorizontalInset = 14.0;
const _compactHorizontalInset = Tray.contentPadding + edgeThickness;
const _cardPadding = EdgeInsets.fromLTRB(
  Tray.contentPadding,
  Tray.contentPadding,
  Tray.contentPadding,
  0,
);
const _fullWidth = double.infinity;
const _rowGap = 10.0;
const _actionTopGap = 4.0;
const _medallionGap = 10.0;
const _nameAmountGap = 8.0;
const _nameBarGap = 5.0;
const _shareBarThickness = 3.0;
const _percentDivisor = 100;
const _minShareFraction = 0.0;
const _maxShareFraction = 1.0;

// MARK: - Mapping
double topCategoryShareFraction(Decimal sharePercent) {
  final fraction = chartRatio(sharePercent, Decimal.fromInt(_percentDivisor));
  return fraction.clamp(_minShareFraction, _maxShareFraction);
}

TopCategoriesBody historyTopCategoriesBodyOf(
  AsyncValue<TopCategoriesViewState> async,
) {
  final value = async.value;
  if (value != null) return value.body;
  if (async.hasError) return const TopCategoriesErrorBody();
  return const TopCategoriesLoadingBody();
}

// MARK: - HistoryTopCategoriesSection
class HistoryTopCategoriesSection extends ConsumerWidget {
  const HistoryTopCategoriesSection({
    super.key,
    required this.selectedDate,
    required this.onOpenTrends,
  });

  final DateTime selectedDate;
  final VoidCallback onOpenTrends;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = TopCategoriesKey.forHistory(
      selectedDate: selectedDate,
      mode: TransactionsScreenMode.daily,
    );
    final provider = topCategoriesViewModelProvider(key);
    final async = ref.watch(provider);
    final body = historyTopCategoriesBodyOf(async);
    void retry() => async.hasValue
        ? ref.read(provider.notifier).retry()
        : ref.invalidate(provider);

    final content = switch (body) {
      TopCategoriesReadyBody(:final rows) => _TopCategoriesCard(
        rows: rows,
        onOpenTrends: onOpenTrends,
      ),
      TopCategoriesLoadingBody() => _LoadingCard(onOpenTrends: onOpenTrends),
      TopCategoriesErrorBody() => _ErrorCard(
        onRetry: retry,
        onOpenTrends: onOpenTrends,
      ),
      TopCategoriesCompactBody() => _CompactAction(onOpenTrends: onOpenTrends),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: historyPageHorizontalInset,
      ),
      child: content,
    );
  }
}

// MARK: - Cards
class _TrayWithAction extends StatelessWidget {
  const _TrayWithAction({required this.content, required this.onOpenTrends});

  final Widget content;
  final VoidCallback onOpenTrends;

  @override
  Widget build(BuildContext context) {
    final action = TrendsDetailAction(onPressed: onOpenTrends);
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TrayHeader(title: historyTopCategoriesTitle),
        content,
        const SizedBox(height: _actionTopGap),
        action,
      ],
    );
    // No bottom padding: the action's 48 px hit box must stay inside this
    // container, so its own blank space serves as the bottom padding.
    final card = Container(
      decoration: Tray.decoration(context),
      padding: _cardPadding,
      child: column,
    );
    return SizedBox(width: _fullWidth, child: card);
  }
}

class _TopCategoriesCard extends StatelessWidget {
  const _TopCategoriesCard({required this.rows, required this.onOpenTrends});

  final List<TopCategoryRow> rows;
  final VoidCallback onOpenTrends;

  @override
  Widget build(BuildContext context) {
    final views = [for (final row in rows) _TopCategoryRowView(row: row)];
    final content = Column(spacing: _rowGap, children: views);
    return _TrayWithAction(content: content, onOpenTrends: onOpenTrends);
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.onOpenTrends});

  final VoidCallback onOpenTrends;

  @override
  Widget build(BuildContext context) {
    return _TrayWithAction(
      content: const LoadingSkeleton(),
      onOpenTrends: onOpenTrends,
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.onRetry, required this.onOpenTrends});

  final VoidCallback onRetry;
  final VoidCallback onOpenTrends;

  @override
  Widget build(BuildContext context) {
    final error = LoadErrorView.box(
      message: historyTopCategoriesErrorMessage,
      onRetry: onRetry,
    );
    return _TrayWithAction(content: error, onOpenTrends: onOpenTrends);
  }
}

class _CompactAction extends StatelessWidget {
  const _CompactAction({required this.onOpenTrends});

  final VoidCallback onOpenTrends;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _compactHorizontalInset),
      child: TrendsDetailAction(onPressed: onOpenTrends),
    );
  }
}

// MARK: - Row
class _TopCategoryRowView extends StatelessWidget {
  const _TopCategoryRowView({required this.row});

  final TopCategoryRow row;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final medallion = IconMedallion.row(icon: row.icon, iconColor: row.color);
    final name = Expanded(child: Text(row.name, style: text.body));
    final amount = Text(formatMoney(row.amount), style: text.small);
    final header = Row(
      spacing: _nameAmountGap,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [name, amount],
    );
    final bar = ShareBar(
      ratio: topCategoryShareFraction(row.sharePercent),
      color: row.color,
      thickness: _shareBarThickness,
    );
    final details = Expanded(
      child: Column(
        spacing: _nameBarGap,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [header, bar],
      ),
    );
    return Row(
      spacing: _medallionGap,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [medallion, details],
    );
  }
}
