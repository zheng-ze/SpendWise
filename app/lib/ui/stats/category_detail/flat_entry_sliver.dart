import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/entries/entry_row.dart';
import 'package:spendwise/ui/common/entries/transaction_row.dart';

class FlatEntrySliver extends StatelessWidget {
  const new({
    required this.rows,
    required this.onDeleteEntry,
    required this.onEntryOpened,
    required this.state,
    super.key,
  });

  final List<TransactionRow> rows;
  final ValueChanged<String> onDeleteEntry;
  final EntryOpener onEntryOpened;
  final LedgerView state;

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        if (!state.entries.containsKey(row.id)) return const SizedBox.shrink();
        return EntryRow(
          key: ValueKey(row.id),
          row: row,
          onOpened: () => onEntryOpened(context, row.id),
          onDeleted: () => onDeleteEntry(row.id),
        );
      },
    );
  }
}
