import 'package:analysis/budgets/budget_counted_entries.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/entries/day_header.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/entries/transaction_cell.dart';
import 'package:spendwise/ui/common/entries/transaction_row.dart';
import 'package:spendwise/ui/common/lists/swipe_row.dart';

const _registerDayGap = 10.0;

class BudgetCountedEntryList extends StatelessWidget {
  const new({
    required this.onDeleteEntry,
    required this.onEntryOpened,
    required this.state,
    required this.counted,
    super.key,
  });

  final ValueChanged<String> onDeleteEntry;
  final EntryOpener onEntryOpened;
  final LedgerView state;
  final List<BudgetCountedEntry> counted;

  @override
  Widget build(BuildContext context) {
    final byDay = <DateTime, List<BudgetCountedEntry>>{};
    for (final row in counted) {
      (byDay[startOfDayUtc(row.entry.date)] ??= []).add(row);
    }
    final days = byDay.entries.toList()..sort((a, b) => b.key.compareTo(a.key));

    return Column(
      children: [
        for (final (index, MapEntry(key: day, value: rows))
            in days.indexed) ...[
          if (index > 0) const SizedBox(height: _registerDayGap),
          _BudgetDayGroup(
            day: day,
            rows: rows,
            onDeleteEntry: onDeleteEntry,
            onEntryOpened: onEntryOpened,
            state: state,
          ),
        ],
      ],
    );
  }
}

class _BudgetDayGroup extends StatelessWidget {
  const new({
    required this.day,
    required this.rows,
    required this.onDeleteEntry,
    required this.onEntryOpened,
    required this.state,
  });

  final DateTime day;
  final List<BudgetCountedEntry> rows;
  final ValueChanged<String> onDeleteEntry;
  final EntryOpener onEntryOpened;
  final LedgerView state;

  @override
  Widget build(BuildContext context) {
    final newestFirst = rows.reversed.toList();
    return Column(
      children: [
        DayHeader.register(day: day, net: -budgetCountedTotal(rows)),
        for (final (index, row) in newestFirst.indexed)
          _CountedEntryRow(
            entry: row.entry,
            onDeleteEntry: onDeleteEntry,
            onEntryOpened: onEntryOpened,
            state: state,
            isLastInDay: index == newestFirst.length - 1,
          ),
      ],
    );
  }
}

class _CountedEntryRow extends StatelessWidget {
  const new({
    required this.entry,
    required this.onDeleteEntry,
    required this.onEntryOpened,
    required this.state,
    required this.isLastInDay,
  });

  final Entry entry;
  final ValueChanged<String> onDeleteEntry;
  final EntryOpener onEntryOpened;
  final LedgerView state;
  final bool isLastInDay;

  @override
  Widget build(BuildContext context) {
    if (!state.entries.containsKey(entry.id)) return const SizedBox.shrink();
    final row = transactionRow(entry, state);
    final cell = TransactionCell.register(
      row: row,
      onTap: () => onEntryOpened(context, entry.id),
      isLastInDay: isLastInDay,
    );
    return SwipeRow(
      itemKey: ValueKey(entry.id),
      itemName: row.title,
      onDeleted: () => onDeleteEntry(entry.id),
      child: cell,
    );
  }
}
