import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/buttons/app_buttons.dart';

const _topSpacing = 12.0;

const _deleteLabel = 'Delete entry';

class EditEntryDeleteAction extends StatelessWidget {
  const new({required this.onDelete, super.key});

  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final action = SecondaryButton(
      key: const ValueKey('edit-entry-delete'),
      label: _deleteLabel,
      destructive: true,
      onPressed: onDelete,
    );

    return Padding(
      padding: const EdgeInsets.only(top: _topSpacing),
      child: action,
    );
  }
}
