import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/lists/medallion_row.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/symbol_map.dart';

// MARK: - Tray

class RecentTray extends StatelessWidget {
  const RecentTray({super.key, required this.recent, required this.viewModel});

  final SectionState<List<OverviewEntryRow>> recent;
  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final entries = switch (recent) {
      SectionFailed() => OverviewLoadError(
        message: overviewRecentErrorTitle,
        onRetry: viewModel.retryReads,
      ),
      SectionLoading() => const LoadingSkeleton(),
      SectionReady(:final value) when value.isEmpty => const OverviewEmptyCopy(
        overviewRecentEmpty,
      ),
      SectionReady(:final value) => RecentRows(
        rows: value,
        onOpen: viewModel.openEntry,
      ),
    };
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(
        title: overviewRecentTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            entries,
            HistoryAction(onPressed: viewModel.requestHistory),
          ],
        ),
      ),
    );
  }
}

// MARK: - Rows

class RecentRows extends StatelessWidget {
  const RecentRows({super.key, required this.rows, required this.onOpen});

  final List<OverviewEntryRow> rows;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, row) in rows.indexed)
          OverviewRowFrame(
            isLast: index == rows.length - 1,
            child: InkWell(
              onTap: () => onOpen(row.entryId),
              child: RecentEntryRowContent(row: row),
            ),
          ),
      ],
    );
  }
}

// MARK: - History Action

class HistoryAction extends StatelessWidget {
  const HistoryAction({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OverviewLinkAction(label: overviewHistoryLink, onPressed: onPressed);
  }
}

// MARK: - Row Content

class RecentEntryRowContent extends StatelessWidget {
  const RecentEntryRowContent({super.key, required this.row});

  final OverviewEntryRow row;

  @override
  Widget build(BuildContext context) {
    return MedallionRow(
      icon: symbolIcon(row.symbolName),
      iconColor: row.color,
      title: row.title,
      subtitle: row.caption,
      trailing: OverviewAmountText(amount: row.amount, kind: row.amountKind),
    );
  }
}
