import 'package:flutter/material.dart';

import 'package:spendwise/ui/shell/shell_confirmation.dart';
import 'package:spendwise/ui/strings/app_strings.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

Future<bool> showDeleteConfirmation(
  BuildContext context, {
  required String itemName,
}) async {
  final confirmed = await showShellConfirmation<bool>(
    context,
    builder: (dialogContext) => Center(
      child: SizedBox(
        width: _dialogWidth,
        child: _DeleteDialog(itemName: itemName),
      ),
    ),
  );

  return confirmed ?? false;
}

const _dialogWidth = 280.0;

class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.itemName});

  static const _cornerRadius = 16.0;

  static const _contentGap = 14.0;

  static const _contentPadding = 16.0;

  final String itemName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_cornerRadius),
      side: BorderSide(color: colors.control),
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(child: _DeleteTitle(itemName: itemName)),
        ),
        const SizedBox(height: _contentGap),
        const _DeleteActions(),
      ],
    );
    final body = Padding(
      padding: const EdgeInsets.all(_contentPadding),
      child: content,
    );
    return Dialog(
      insetPadding: EdgeInsets.zero,
      backgroundColor: colors.raised,
      shape: shape,
      child: body,
    );
  }
}

class _DeleteTitle extends StatelessWidget {
  const _DeleteTitle({required this.itemName});

  final String itemName;

  @override
  Widget build(BuildContext context) {
    return Text(
      deleteTitle(itemName),
      style: context.text.title.copyWith(fontWeight: SpendWiseText.semibold),
    );
  }
}

class _DeleteActions extends StatelessWidget {
  const _DeleteActions();

  static const _actionSpacing = 18.0;

  static const _actionOverflowSpacing = 8.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cancel = TextButton(
      onPressed: () => Navigator.of(context).pop(false),
      child: const Text(deleteCancelLabel),
    );
    final confirmStyle = FilledButton.styleFrom(
      backgroundColor: colors.error,
      foregroundColor: colors.onAction,
    );
    final confirm = FilledButton(
      style: confirmStyle,
      onPressed: () => Navigator.of(context).pop(true),
      child: const Text(deleteConfirmLabel),
    );
    return OverflowBar(
      alignment: MainAxisAlignment.end,
      spacing: _actionSpacing,
      overflowSpacing: _actionOverflowSpacing,
      children: [cancel, confirm],
    );
  }
}
