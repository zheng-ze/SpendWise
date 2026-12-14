import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

// MARK: - Constants
const _captionSeparator = ' / ';

// MARK: - Types
class OverviewAttention extends Equatable {
  OverviewAttention({
    required this.countLabel,
    required List<OverviewEntryRow> rows,
  }) : rows = List.unmodifiable(rows);

  final String countLabel;
  final List<OverviewEntryRow> rows;

  @override
  List<Object?> get props => [countLabel, rows];
}

// MARK: - Mapping

/// Null when nothing needs attention, so the widget renders nothing.
OverviewAttention? overviewAttention(
  List<AttentionItem> items,
  LedgerView ledger,
) {
  if (items.isEmpty) return null;

  final shown = items.take(overviewAttentionRowLimit);
  final rows = [
    for (final item in shown)
      ?switch (item) {
        EntryWithoutCategory() => _entryWithoutCategoryRow(item, ledger),
      },
  ];
  return OverviewAttention(countLabel: _countLabel(items.length), rows: rows);
}

String _countLabel(int count) => count == 1
    ? overviewAttentionOneItem
    : '$count$overviewAttentionItemsSuffix';

OverviewEntryRow? _entryWithoutCategoryRow(
  EntryWithoutCategory item,
  LedgerView ledger,
) {
  final entry = ledger.entries[item.entryID];
  if (entry == null) return null;

  final row = transactionRow(entry, ledger);
  final caption = [
    formatDayMonthShort(item.date),
    _fixLabel(item.fix),
  ].join(_captionSeparator);
  return OverviewEntryRow(
    entryId: item.entryID,
    title: item.name.isEmpty ? row.title : item.name,
    caption: caption,
    symbolName: row.symbolName,
    color: row.color,
    amount: item.amount,
    amountKind: row.amountKind,
  );
}

String _fixLabel(AttentionFix fix) => switch (fix) {
  AttentionFix.chooseCategory => overviewAttentionChooseCategory,
};
