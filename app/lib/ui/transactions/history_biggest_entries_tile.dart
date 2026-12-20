import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/lists/date_badge.dart';
import 'package:spendwise/ui/common/lists/medallion_row.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_view_state.dart';

const historyBiggestEntryRowVerticalPadding = 7.0;
const _amountMaxWidth = 120.0;

class HistoryBiggestEntriesTile extends StatelessWidget {
  const HistoryBiggestEntriesTile({
    super.key,
    required this.rows,
    required this.onOpenEntry,
  });

  final List<BiggestEntryRow> rows;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, row) in rows.indexed)
          _BiggestEntryRowFrame(
            isLast: index == rows.length - 1,
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: () => onOpenEntry(row.entryId),
                child: _BiggestEntryRowContent(row: row),
              ),
            ),
          ),
      ],
    );
  }
}

class _BiggestEntryRowFrame extends StatelessWidget {
  const _BiggestEntryRowFrame({required this.isLast, required this.child});

  final bool isLast;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final divider = edgeSide(context.colors);
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: historyBiggestEntryRowVerticalPadding,
      ),
      decoration: isLast
          ? null
          : BoxDecoration(border: Border(bottom: divider)),
      child: child,
    );
  }
}

class _BiggestEntryRowContent extends StatelessWidget {
  const _BiggestEntryRowContent({required this.row});

  final BiggestEntryRow row;

  @override
  Widget build(BuildContext context) {
    final badge = DateBadge(
      day: '${row.date.day}',
      month: formatMonthShort(row.date),
    );
    final figure = AmountText(amount: row.amount, kind: AmountKind.expense);
    final guard = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _amountMaxWidth),
      child: FittedBox(fit: BoxFit.scaleDown, child: figure),
    );
    return MedallionRow(
      leading: badge,
      title: row.title,
      subtitle: row.caption,
      trailing: guard,
    );
  }
}
