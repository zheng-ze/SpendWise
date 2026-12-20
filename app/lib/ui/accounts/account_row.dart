import 'package:domain/domain.dart';
import 'package:flutter/material.dart';

import 'package:spendwise/ui/accounts/account_sections.dart';
import 'package:spendwise/ui/common/lists/icon_medallion.dart';
import 'package:spendwise/ui/common/lists/swipe_row.dart';
import 'package:spendwise/ui/format/account_type_format.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';

class AccountRowTile extends StatelessWidget {
  const AccountRowTile({
    super.key,
    required this.row,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onTap,
    required this.onAccountDeleted,
    required this.onAccountEdit,
    required this.onOpenAccountAlone,
    required this.onOpenPocket,
    required this.onPocketDeleted,
    required this.onPocketEdit,
  });

  final AccountRow row;
  final bool expanded;
  final VoidCallback? onToggleExpanded;
  final VoidCallback onTap;
  final VoidCallback onAccountDeleted;
  final VoidCallback onAccountEdit;
  final VoidCallback onOpenAccountAlone;
  final void Function(PocketRow pocket) onOpenPocket;
  final void Function(PocketRow pocket) onPocketDeleted;
  final void Function(PocketRow pocket) onPocketEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwipeRow(
          itemKey: ValueKey('account-${row.id}'),
          itemName: row.name,
          onDeleted: onAccountDeleted,
          onEdit: onAccountEdit,
          child: _AccountRowBody(
            row: row,
            expanded: expanded,
            onToggleExpanded: onToggleExpanded,
            onTap: onTap,
          ),
        ),
        if (expanded) ...[
          _SubRow(
            title: 'Excluding subpockets',
            amount: row.ownBalance,
            onTap: onOpenAccountAlone,
          ),
          for (final pocket in row.pockets)
            SwipeRow(
              itemKey: ValueKey('pocket-${pocket.id}'),
              itemName: pocket.name,
              onDeleted: () => onPocketDeleted(pocket),
              onEdit: () => onPocketEdit(pocket),
              child: _SubRow(
                title: pocket.name,
                amount: pocket.balance,
                onTap: () => onOpenPocket(pocket),
              ),
            ),
        ],
      ],
    );
  }
}

class _AccountRowBody extends StatelessWidget {
  const _AccountRowBody({
    required this.row,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onTap,
  });

  final AccountRow row;
  final bool expanded;
  final VoidCallback? onToggleExpanded;
  final VoidCallback onTap;

  static const _rowHorizontalPadding = 8.0;
  static const _rowVerticalPadding = 10.0;
  static const _medallionTextGap = 10.0;
  static const _titleCaptionGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final textDirection = Directionality.of(context);
    final expandControl = onToggleExpanded == null
        ? null
        : IconButton(
            tooltip: expanded ? 'Collapse pockets' : 'Expand pockets',
            icon: Icon(
              expanded
                  ? Icons.expand_more
                  : textDirection == TextDirection.rtl
                  ? Icons.chevron_left
                  : Icons.chevron_right,
            ),
            onPressed: onToggleExpanded,
          );
    final medallion = IconMedallion.row(icon: _accountIcon(row.type));
    final title = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            row.name,
            style: theme.textTheme.bodyLarge,
            maxLines: userNameMaxLines,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: _titleCaptionGap),
          Text(
            accountTypeLabel(row.type),
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.colors.subtext,
            ),
          ),
        ],
      ),
    );
    final cycleCaption = switch (row.amount) {
      CardAmounts(:final cycleAmount?, :final nextCut?) =>
        'Cycle ${formatMoney(cycleAmount, symbol: false)} / '
            'Closes ${formatDayMonthLong(nextCut)}',
      SingleTotal() || CardAmounts() => null,
    };
    final amount = switch (row.amount) {
      SingleTotal(:final total) => Text(
        formatMoney(total, symbol: false),
        style: theme.textTheme.titleSmall?.copyWith(
          color: AmountStyle.of(context, signedValue: total).color,
        ),
      ),
      CardAmounts(:final payable) => Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatMoney(payable, symbol: false),
            style: theme.textTheme.titleSmall?.copyWith(
              color: AmountStyle.of(context, kind: AmountKind.expense).color,
            ),
          ),
          if (cycleCaption != null)
            Text(
              cycleCaption,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    };
    final rowContent = Row(
      children: [
        medallion,
        const SizedBox(width: _medallionTextGap),
        title,
        amount,
        ?expandControl,
      ],
    );
    final padded = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _rowHorizontalPadding,
        vertical: _rowVerticalPadding,
      ),
      child: rowContent,
    );

    return InkWell(onTap: onTap, child: padded);
  }

  IconData _accountIcon(AccountType type) => switch (type) {
    AccountType.cash => Icons.account_balance_wallet_outlined,
    AccountType.checking => Icons.account_balance_outlined,
    AccountType.savings => Icons.savings_outlined,
    AccountType.card => Icons.credit_card_outlined,
    AccountType.prepaid => Icons.payments_outlined,
    AccountType.investment => Icons.trending_up,
    AccountType.insurance => Icons.shield_outlined,
    AccountType.other => Icons.account_balance_wallet_outlined,
    AccountType.loan => Icons.request_quote_outlined,
    AccountType.overdraft => Icons.warning_amber_outlined,
  };
}

class _SubRow extends StatelessWidget {
  const _SubRow({
    required this.title,
    required this.amount,
    required this.onTap,
  });

  final String title;
  final Decimal amount;
  final VoidCallback onTap;

  static const _subRowLeftInset = 48.0;
  static const _subRowVerticalPadding = 10.0;
  static const _subRowRightPadding = 8.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(border: bottomEdgeBorder(context.colors)),
        padding: const EdgeInsetsDirectional.fromSTEB(
          _subRowLeftInset,
          _subRowVerticalPadding,
          _subRowRightPadding,
          _subRowVerticalPadding,
        ),
        child: Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.bodyMedium)),
            Text(
              formatMoney(amount, symbol: false),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AmountStyle.of(context, signedValue: amount).color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
