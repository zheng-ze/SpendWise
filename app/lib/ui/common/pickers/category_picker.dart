import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/lists/category_icon.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/pickers/two_column_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/format/color_hex.dart';

const _rootIconSize = 28.0;

const _childIconSize = 24.0;

Future<PickerOutcome?> showCategoryPickerSheet({
  required BuildContext context,
  required LedgerView state,
  required CategoryKind kind,
  String? selectedId,
  AppSheetPresentation Function(BuildContext)? sheetPresentation,
  PickerRouteCallback? onRouteCreated,
}) {
  final ofKind = state.categories.values.where(
    (category) => category.kind == kind && category.lifecycle.isActive,
  );
  final roots = ofKind.where((category) => category.parentID == null).toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  final children =
      ofKind.where((category) => category.parentID != null).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
  final byParent = <String, List<TransactionCategory>>{};
  for (final category in children) {
    final parentID = category.parentID;
    if (parentID == null) continue;
    (byParent[parentID] ??= []).add(category);
  }

  final groups = [
    for (final root in roots)
      PickerOption(
        id: root.id,
        label: root.name,
        leading: CategoryIcon(
          symbolName: root.symbol,
          color: parseColorHex(root.colorHex),
          size: _rootIconSize,
        ),
        children: [
          for (final child
              in byParent[root.id] ?? const <TransactionCategory>[])
            PickerOption(
              id: child.id,
              label: child.name,
              leading: CategoryIcon(
                symbolName: child.symbol,
                color: parseColorHex(child.colorHex),
                size: _childIconSize,
              ),
            ),
        ],
      ),
  ];

  return showTwoColumnPickerSheet(
    context: context,
    title: 'Category',
    groups: groups,
    selectedId: selectedId,
    sheetPresentation: sheetPresentation,
    onRouteCreated: onRouteCreated,
  );
}
