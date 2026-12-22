import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/lists/medallion_row.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/symbol_map.dart';

class RecentTray extends StatelessWidget {
  const new({required this.recent, required this.viewModel, super.key});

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

class RecentRows extends StatelessWidget {
  const new({required this.rows, required this.onOpen, super.key});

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
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: () => onOpen(row.entryId),
                child: RecentEntryRowContent(row: row),
              ),
            ),
          ),
      ],
    );
  }
}

class HistoryAction extends StatelessWidget {
  const new({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OverviewLinkAction(label: overviewHistoryLink, onPressed: onPressed);
  }
}

class RecentEntryRowContent extends StatelessWidget {
  const new({required this.row, super.key});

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
