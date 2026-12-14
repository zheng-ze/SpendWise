import 'package:flutter/material.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/lists/date_badge.dart';
import 'package:spendwise/ui/common/lists/medallion_row.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/symbol_map.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - Tray

class ComingUpTray extends StatelessWidget {
  const ComingUpTray({
    super.key,
    required this.upcoming,
    required this.onRetry,
  });

  final SectionState<List<OverviewUpcomingRow>> upcoming;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final content = switch (upcoming) {
      SectionFailed() => OverviewLoadError(
        message: overviewComingUpErrorTitle,
        onRetry: onRetry,
      ),
      SectionLoading() => const LoadingSkeleton(),
      SectionReady(:final value) when value.isEmpty => const OverviewEmptyCopy(
        overviewComingUpEmpty,
      ),
      SectionReady(:final value) => ComingUpRows(rows: value),
    };
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(
        title: overviewComingUpTitle,
        trailing: const OverviewEmptyCopy(overviewComingUpWindow),
        child: content,
      ),
    );
  }
}

// MARK: - Rows

class ComingUpRows extends StatelessWidget {
  const ComingUpRows({super.key, required this.rows});

  final List<OverviewUpcomingRow> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (index, row) in rows.indexed)
          OverviewRowFrame(
            isLast: index == rows.length - 1,
            child: UpcomingRowContent(row: row),
          ),
      ],
    );
  }
}

// MARK: - Row Content

class UpcomingRowContent extends StatelessWidget {
  const UpcomingRowContent({super.key, required this.row});

  final OverviewUpcomingRow row;

  static const _statementIconSize = 17.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final amount = row.amount;
    final kind = row.amountKind;
    final Widget trailing = amount == null || kind == null
        ? Padding(
            padding: const EdgeInsets.only(left: overviewRowTrailingGap),
            child: Icon(
              symbolIcon(overviewStatementSymbol),
              size: _statementIconSize,
              color: colors.text,
            ),
          )
        : OverviewAmountText(amount: amount, kind: kind);
    return MedallionRow(
      leading: DateBadge(day: row.day, month: row.month),
      title: row.title,
      subtitle: row.caption,
      trailing: trailing,
    );
  }
}
