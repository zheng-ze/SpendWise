import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/entries/transaction_cell.dart';
import 'package:spendwise/ui/common/entries/transaction_row.dart';
import 'package:spendwise/ui/common/lists/swipe_row.dart';

class EntryRow extends StatelessWidget {
  const new({
    required this.row,
    required this.onOpened,
    required this.onDeleted,
    super.key,
  }) : isLastInDay = null;

  const new register({
    required this.row,
    required this.onOpened,
    required this.onDeleted,
    required bool this.isLastInDay,
    super.key,
  });

  final TransactionRow row;
  final VoidCallback onOpened;
  final VoidCallback onDeleted;
  final bool? isLastInDay;

  @override
  Widget build(BuildContext context) {
    final isLastInDay = this.isLastInDay;
    final cell = isLastInDay == null
        ? TransactionCell(row: row, onTap: onOpened)
        : TransactionCell.register(
            row: row,
            onTap: onOpened,
            isLastInDay: isLastInDay,
          );
    return SwipeRow(
      itemKey: ValueKey(row.id),
      itemName: row.title,
      onDeleted: onDeleted,
      child: cell,
    );
  }
}
