import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/entries/transaction_cell.dart';
import 'package:spendwise/ui/common/entries/transaction_row.dart';
import 'package:spendwise/ui/common/lists/swipe_row.dart';

class EntryRow extends StatelessWidget {
  const new({
    required this.row,
    required this.onDeleteEntry,
    required this.onEntryOpened,
    required this.state,
    super.key,
  });

  final TransactionRow row;
  final ValueChanged<String> onDeleteEntry;
  final EntryOpener onEntryOpened;
  final LedgerView state;

  @override
  Widget build(BuildContext context) {
    final entry = state.entries[row.id];
    if (entry == null) return const SizedBox.shrink();

    return SwipeRow(
      itemKey: ValueKey(entry.id),
      itemName: row.title,
      onDeleted: () => onDeleteEntry(entry.id),
      child: TransactionCell(
        row: row,
        onTap: () => onEntryOpened(context, entry.id),
      ),
    );
  }
}
