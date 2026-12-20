import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/lists/category_icon.dart';
import 'package:spendwise/ui/common/lists/icon_medallion.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/symbol_map.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';
import 'package:spendwise/ui/transactions/daily_list/register_insets.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

class TransactionCell extends StatelessWidget {
  const TransactionCell({super.key, required this.row, this.onTap})
    : isRegisterStyle = false,
      isLastInDay = false;

  const TransactionCell.register({
    super.key,
    required this.row,
    this.onTap,
    required this.isLastInDay,
  }) : isRegisterStyle = true;

  final TransactionRow row;
  final VoidCallback? onTap;
  final bool isRegisterStyle;
  final bool isLastInDay;

  static const _cellHorizontalPadding = 16.0;
  static const _cellVerticalPadding = 10.0;
  static const _contentGap = 12.0;

  @override
  Widget build(BuildContext context) {
    if (isRegisterStyle) {
      return _RegisterTransactionCell(
        row: row,
        onTap: onTap,
        isLastInDay: isLastInDay,
      );
    }

    final theme = Theme.of(context);
    final captionStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _cellHorizontalPadding,
          vertical: _cellVerticalPadding,
        ),
        child: Row(
          children: [
            CategoryIcon(symbolName: row.symbolName, color: row.color),
            const SizedBox(width: _contentGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.title, style: theme.textTheme.bodyMedium),
                  if (row.note.isNotEmpty)
                    Text(
                      row.note,
                      style: captionStyle,
                      maxLines: userNoteMaxLines,
                      overflow: TextOverflow.ellipsis,
                    ),
                  Text(row.accountLine, style: captionStyle),
                ],
              ),
            ),
            const SizedBox(width: _contentGap),
            AmountText(
              amount: row.amount,
              kind: row.amountKind,
              size: AmountTextSize.row,
            ),
          ],
        ),
      ),
    );
  }
}

class _RegisterTransactionCell extends StatelessWidget {
  const _RegisterTransactionCell({
    required this.row,
    required this.isLastInDay,
    this.onTap,
  });

  final TransactionRow row;
  final bool isLastInDay;
  final VoidCallback? onTap;

  static const _cellVerticalInset = 8.0;
  static const _contentGap = 9.0;
  static const _amountGap = 8.0;
  static const _rowCornerRadius = 14.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final subtitleStyle = context.text.caption.copyWith(color: colors.subtext);
    final titleStyle = context.text.body.copyWith(
      fontWeight: SpendWiseText.semibold,
      color: colors.text,
    );
    final primaryText = row.displayTitle;
    final secondaryText = row.note.isEmpty
        ? row.accountLine
        : '${row.title} / ${row.accountLine}';
    final border = edgeSide(colors);
    final decoration = BoxDecoration(
      border: Border(left: border, right: border, bottom: border),
      borderRadius: isLastInDay
          ? const BorderRadius.vertical(
              bottom: Radius.circular(_rowCornerRadius),
            )
          : null,
    );
    final icon = IconMedallion.row(
      icon: symbolIcon(row.symbolName),
      iconColor: row.color,
    );
    final description = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(primaryText, style: titleStyle),
          Text(secondaryText, style: subtitleStyle),
        ],
      ),
    );
    final amount = AmountText(amount: row.amount, kind: row.amountKind);
    final content = Ink(
      decoration: decoration,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: registerInnerHorizontalInset,
          vertical: _cellVerticalInset,
        ),
        child: Row(
          children: [
            icon,
            const SizedBox(width: _contentGap),
            description,
            const SizedBox(width: _amountGap),
            amount,
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: registerPageMargin,
      ),
      child: Material(
        color: colors.surface,
        borderRadius: decoration.borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: colors.interactionSurface,
          highlightColor: colors.interactionSurface,
          child: content,
        ),
      ),
    );
  }
}
