import 'package:flutter/material.dart';
import 'package:spendwise/ui/common/buttons/app_buttons.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/shell/shell_sheet_presentation.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';

const _bodyPadding = EdgeInsetsDirectional.fromSTEB(16, 4, 16, 16);

const _rowVerticalPadding = 4.0;

const _pocketIndent = 28.0;

const _accountIndent = 0.0;

const _amountGap = 12.0;

Future<Set<String>?> openAccountPicker(
  BuildContext context, {
  required List<OverviewAccountChoice> choices,
  required Set<String> chosen,
}) {
  return showAppSheet<Set<String>>(
    context,
    presentation: shellSheetPresentation(context),
    presentationResolver: shellSheetPresentation,
    builder: (_) => _AccountPickerSheet(choices: choices, chosen: chosen),
  );
}

class _AccountPickerSheet extends StatefulWidget {
  const _AccountPickerSheet({required this.choices, required this.chosen});

  final List<OverviewAccountChoice> choices;
  final Set<String> chosen;

  @override
  State<_AccountPickerSheet> createState() => _AccountPickerSheetState();
}

class _AccountPickerSheetState extends State<_AccountPickerSheet> {
  Set<String>? _toggled;

  Set<String> get _draft => _toggled ?? widget.chosen;

  void _toggle(String id) {
    setState(() => _toggled = toggledAccountChoice(_draft, id));
  }

  @override
  Widget build(BuildContext context) {
    final done = PrimaryButton(
      label: overviewEditDone,
      onPressed: () => Navigator.of(context).pop(_draft),
    );
    final header = AppPickerHeader(
      title: overviewAccountPickerTitle,
      trailing: done,
    );
    final list = _ChoiceList(
      choices: widget.choices,
      chosen: _draft,
      onToggle: _toggle,
    );
    final body = Padding(padding: _bodyPadding, child: list);
    return AppSheet(
      header: header,
      body: Material(type: MaterialType.transparency, child: body),
    );
  }
}

class _ChoiceList extends StatelessWidget {
  const _ChoiceList({
    required this.choices,
    required this.chosen,
    required this.onToggle,
  });

  final List<OverviewAccountChoice> choices;
  final Set<String> chosen;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    if (choices.isEmpty) return const SizedBox.shrink();
    final rows = [
      for (final choice in choices)
        _ChoiceRow(
          key: ValueKey(choice.id),
          choice: choice,
          isChosen: chosen.contains(choice.id),
          onToggle: () => onToggle(choice.id),
        ),
    ];
    return Tray(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      child: Column(children: rows),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    super.key,
    required this.choice,
    required this.isChosen,
    required this.onToggle,
  });

  final OverviewAccountChoice choice;
  final bool isChosen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final nameStyle = context.text.body.copyWith(color: context.colors.text);
    final totalStyle = context.text.body.copyWith(
      color: context.colors.subtext,
    );
    final checkbox = Checkbox(value: isChosen, onChanged: (_) => onToggle());
    final name = Expanded(
      child: Text(
        choice.name,
        style: nameStyle,
        maxLines: userNameMaxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );
    final total = Text(choice.total, style: totalStyle);
    final indent = choice.isPocket ? _pocketIndent : _accountIndent;
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: indent,
          top: _rowVerticalPadding,
          bottom: _rowVerticalPadding,
        ),
        child: Row(
          children: [
            checkbox,
            name,
            const SizedBox(width: _amountGap),
            total,
          ],
        ),
      ),
    );
  }
}
