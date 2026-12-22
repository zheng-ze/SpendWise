import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/transactions/daily_list/entry_row.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

class FlatEntrySliver extends StatelessWidget {
  const new({
    required this.rows,
    required this.onDeleteEntry,
    required this.state,
    super.key,
  });

  final List<TransactionRow> rows;
  final ValueChanged<String> onDeleteEntry;
  final LedgerView state;

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        return EntryRow(
          key: ValueKey(row.id),
          row: row,
          onDeleteEntry: onDeleteEntry,
          state: state,
        );
      },
    );
  }
}
