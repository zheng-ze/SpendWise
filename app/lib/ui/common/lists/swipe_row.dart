import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/feedback/delete_confirmation.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

class SwipeRow extends StatelessWidget {
  const new({
    required this.itemKey,
    required this.itemName,
    required this.onDeleted,
    required this.child,
    super.key,
    this.onEdit,
  });

  final Key itemKey;
  final String itemName;
  final VoidCallback onDeleted;
  final VoidCallback? onEdit;
  final Widget child;

  static const AlignmentDirectional _editBackgroundAlignment =
      AlignmentDirectional.centerStart;
  static const AlignmentDirectional _deleteBackgroundAlignment =
      AlignmentDirectional.centerEnd;
  static const IconData _editIcon = Icons.edit_outlined;
  static const IconData _deleteIcon = Icons.delete_outline;
  static const _deleteActionLabelPrefix = 'Delete';
  static const _editActionLabelPrefix = 'Edit';

  Future<bool> _confirmAndDelete(BuildContext context) async {
    final confirmed = await showDeleteConfirmation(context, itemName: itemName);
    if (confirmed) onDeleted();
    return confirmed;
  }

  Future<bool> _confirmDismiss(
    BuildContext context,
    DismissDirection direction,
  ) async {
    final editCallback = onEdit;
    if (direction == DismissDirection.startToEnd && editCallback != null) {
      editCallback();
      return false;
    }
    final confirmed = await _confirmAndDelete(context);
    return confirmed;
  }

  @override
  Widget build(BuildContext context) {
    final editCallback = onEdit;
    final editSemanticsActions = editCallback == null
        ? null
        : <CustomSemanticsAction, VoidCallback>{
            CustomSemanticsAction(label: '$_editActionLabelPrefix $itemName'):
                editCallback,
          };
    final deleteBackground = _ActionBackground(
      color: Theme.of(context).colorScheme.error,
      alignment: _deleteBackgroundAlignment,
      icon: _deleteIcon,
    );
    final editBackground = _ActionBackground(
      color: context.colors.action,
      alignment: _editBackgroundAlignment,
      icon: _editIcon,
    );
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(
          label: '$_deleteActionLabelPrefix $itemName',
        ): () =>
            _confirmAndDelete(context),
        ...?editSemanticsActions,
      },
      child: Dismissible(
        key: itemKey,
        direction: onEdit == null
            ? DismissDirection.endToStart
            : DismissDirection.horizontal,
        background: onEdit == null ? deleteBackground : editBackground,
        secondaryBackground: onEdit == null ? null : deleteBackground,
        confirmDismiss: (direction) => _confirmDismiss(context, direction),
        child: child,
      ),
    );
  }
}

class _ActionBackground extends StatelessWidget {
  const new({required this.color, required this.alignment, required this.icon});

  final Color color;
  final AlignmentGeometry alignment;
  final IconData icon;

  static const _horizontalPadding = 20.0;
  static const _iconSize = 24.0;

  @override
  Widget build(BuildContext context) {
    final glyph = Icon(icon, size: _iconSize, color: context.colors.onAction);
    final aligned = Align(alignment: alignment, child: glyph);
    return ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
        child: aligned,
      ),
    );
  }
}
