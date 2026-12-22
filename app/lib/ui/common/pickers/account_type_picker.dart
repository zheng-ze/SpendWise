import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/format/account_type_format.dart';
import 'package:spendwise/ui/strings/app_strings.dart';

const EdgeInsets _emptyContentPadding = EdgeInsets.zero;

class AccountTypePicker extends StatelessWidget {
  const new({
    required this.selected,
    required this.onSelected,
    super.key,
    this.sheetPresentation,
  });

  final AccountType selected;
  final ValueChanged<AccountType> onSelected;

  final AppSheetPresentation Function(BuildContext)? sheetPresentation;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: _emptyContentPadding,
        title: const Text(accountTypeFieldLabel),
        trailing: Text(accountTypeLabel(selected)),
        onTap: () => _pick(context),
      ),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final chosen = await showPickerAppSheet<AccountType>(
      context,
      presentation: sheetPresentation,
      builder: (routeContext) => AppPickerSheet(
        title: 'Account type',
        body: _AccountTypeOptions(
          selected: selected,
          onSelected: (type) => Navigator.of(routeContext).pop(type),
        ),
      ),
    );
    if (!context.mounted || chosen == null) return;
    onSelected(chosen);
  }
}

class _AccountTypeOptions extends StatelessWidget {
  const new({required this.selected, required this.onSelected});

  final AccountType selected;
  final ValueChanged<AccountType> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final type in AccountType.values)
          Material(
            type: MaterialType.transparency,
            child: ListTile(
              title: Text(accountTypeLabel(type)),
              trailing: type == selected ? const Icon(Icons.check) : null,
              onTap: () => onSelected(type),
            ),
          ),
      ],
    );
  }
}
