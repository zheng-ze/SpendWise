import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/text_measure.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/transactions/history_biggest_entries_tile.dart';
import 'package:spendwise/ui/transactions/history_by_account_tile.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_view_model.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_view_state.dart';
import 'package:spendwise/ui/transactions/top_categories_section.dart';

// MARK: - Constants
const historyBiggestEntriesTitle = 'Biggest entries';
const historyByAccountTitle = 'By account';
const historyBiggestEntriesErrorMessage = "Couldn't load your biggest entries";
const historyByAccountErrorMessage = "Couldn't load spending by account";

const _biggestEntriesAsideSuffix = ', spending';
const _trayTopGap = 10.0;
const _headerMinGap = 8.0;

// MARK: - Mapping
HistoryMonthTilesBody historyMonthTilesBodyOf(
  AsyncValue<HistoryMonthTilesViewState> async,
) {
  final value = async.value;
  if (value != null) return value.body;
  if (async.hasError) {
    return const HistoryMonthTilesShown(
      biggest: SectionFailed<List<BiggestEntryRow>>(),
      byAccount: SectionFailed<List<AccountActivityRow>>(),
    );
  }
  return const HistoryMonthTilesShown(
    biggest: SectionLoading<List<BiggestEntryRow>>(),
    byAccount: SectionLoading<List<AccountActivityRow>>(),
  );
}

// MARK: - HistoryMonthTilesSection
class HistoryMonthTilesSection extends ConsumerWidget {
  const HistoryMonthTilesSection({
    super.key,
    required this.selectedDate,
    required this.onOpenEntry,
  });

  final DateTime selectedDate;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = HistoryMonthTilesKey.forMonth(selectedDate);
    final provider = historyMonthTilesViewModelProvider(key);
    final async = ref.watch(provider);
    final body = historyMonthTilesBodyOf(async);
    void retry() => async.hasValue
        ? ref.read(provider.notifier).retry()
        : ref.invalidate(provider);

    return switch (body) {
      HistoryMonthTilesHidden() => const SizedBox.shrink(),
      HistoryMonthTilesShown(:final biggest, :final byAccount) => _ShownTiles(
        month: key.month,
        biggest: biggest,
        byAccount: byAccount,
        onOpenEntry: onOpenEntry,
        onRetry: retry,
      ),
    };
  }
}

// MARK: - Trays
class _ShownTiles extends StatelessWidget {
  const _ShownTiles({
    required this.month,
    required this.biggest,
    required this.byAccount,
    required this.onOpenEntry,
    required this.onRetry,
  });

  final DateTime month;
  final SectionState<List<BiggestEntryRow>> biggest;
  final SectionState<List<AccountActivityRow>> byAccount;
  final ValueChanged<String> onOpenEntry;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final monthName = formatMonthName(month);
    final biggestBody = switch (biggest) {
      SectionLoading() => const LoadingSkeleton(),
      SectionFailed() => LoadErrorView.box(
        message: historyBiggestEntriesErrorMessage,
        onRetry: onRetry,
      ),
      SectionReady(value: final content) => HistoryBiggestEntriesTile(
        rows: content,
        onOpenEntry: onOpenEntry,
      ),
    };
    final byAccountBody = switch (byAccount) {
      SectionLoading() => const LoadingSkeleton(),
      SectionFailed() => LoadErrorView.box(
        message: historyByAccountErrorMessage,
        onRetry: onRetry,
      ),
      SectionReady(value: final content) => HistoryByAccountTile(rows: content),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TileTray(
          title: historyBiggestEntriesTitle,
          aside: '$monthName$_biggestEntriesAsideSuffix',
          child: biggestBody,
        ),
        _TileTray(
          title: historyByAccountTitle,
          aside: monthName,
          child: byAccountBody,
        ),
      ],
    );
  }
}

class _TileTray extends StatelessWidget {
  const _TileTray({
    required this.title,
    required this.aside,
    required this.child,
  });

  final String title;
  final String aside;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final style = context.text.body.copyWith(color: context.colors.subtext);
    final titleStyle = context.text.title.copyWith(
      fontWeight: SpendWiseText.semibold,
    );
    final tray = LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth - Tray.contentPadding * 2;
        final headerWidth =
            historyTextWidth(context, title, titleStyle) +
            historyTextWidth(context, aside, style) +
            _headerMinGap;
        final header = TrayHeader(
          title: title,
          trailing: Text(aside, style: style),
          stacked: headerWidth > contentWidth,
        );
        return Tray(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [header, child],
          ),
        );
      },
    );
    return Padding(
      padding: const EdgeInsets.only(
        left: historyPageHorizontalInset,
        top: _trayTopGap,
        right: historyPageHorizontalInset,
      ),
      child: tray,
    );
  }
}
