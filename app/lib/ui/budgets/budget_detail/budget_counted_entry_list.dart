import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_counted_entries.dart';
import 'package:spendwise/ui/common/lists/swipe_row.dart';
import 'package:spendwise/ui/transactions/daily_list/day_header.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_cell.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';
import 'package:spendwise/ui/transactions/entry/edit_entry_presenter.dart';

// MARK: - Constants
const _registerDayGap = 10.0;

// MARK: - BudgetCountedEntryList
class BudgetCountedEntryList extends StatelessWidget {
  const BudgetCountedEntryList({
    super.key,
    required this.onDeleteEntry,
    required this.state,
    required this.counted,
  });

  final ValueChanged<String> onDeleteEntry;
  final LedgerView state;
  final List<BudgetCountedEntry> counted;

  @override
  Widget build(BuildContext context) {
    final byDay = <DateTime, List<BudgetCountedEntry>>{};
    for (final row in counted) {
      (byDay[startOfDayUtc(row.entry.date)] ??= []).add(row);
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      children: [
        for (final (index, day) in days.indexed) ...[
          if (index > 0) const SizedBox(height: _registerDayGap),
          _BudgetDayGroup(
            day: day,
            rows: byDay[day]!,
            onDeleteEntry: onDeleteEntry,
            state: state,
          ),
        ],
      ],
    );
  }
}

// MARK: - BudgetDayGroup
class _BudgetDayGroup extends StatelessWidget {
  const _BudgetDayGroup({
    required this.day,
    required this.rows,
    required this.onDeleteEntry,
    required this.state,
  });

  final DateTime day;
  final List<BudgetCountedEntry> rows;
  final ValueChanged<String> onDeleteEntry;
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
            state: state,
            isLastInDay: index == newestFirst.length - 1,
          ),
      ],
    );
  }
}

// MARK: - CountedEntryRow
class _CountedEntryRow extends ConsumerWidget {
  const _CountedEntryRow({
    required this.entry,
    required this.onDeleteEntry,
    required this.state,
    required this.isLastInDay,
  });

  final Entry entry;
  final ValueChanged<String> onDeleteEntry;
  final LedgerView state;
  final bool isLastInDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!state.entries.containsKey(entry.id)) return const SizedBox.shrink();
    final row = transactionRow(entry, state);
    final cell = TransactionCell.register(
      row: row,
      onTap: () => openEditEntry(context: context, ref: ref, entryId: entry.id),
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
