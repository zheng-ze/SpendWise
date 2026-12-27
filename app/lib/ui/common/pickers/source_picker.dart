import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/pickers/two_column_picker_sheet.dart';

Future<PickerOutcome?> showSourcePickerSheet({
  required BuildContext context,
  required String title,
  required LedgerView state,
  String? selectedId,
  PickerRouteCallback? onRouteCreated,
}) {
  final groups = [
    for (final account in state.activeAccounts)
      PickerOption(
        id: account.id,
        label: account.name,
        children: [
          for (final pocket in state.activePockets(account))
            PickerOption(id: pocket.id, label: pocket.name),
        ],
      ),
  ];

  return showTwoColumnPickerSheet(
    context: context,
    title: title,
    groups: groups,
    selectedId: selectedId,
    onRouteCreated: onRouteCreated,
  );
}
