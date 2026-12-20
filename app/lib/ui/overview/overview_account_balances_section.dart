import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';

const _lineGap = 4.0;
const _labelGap = 10.0;
const _breakdownIndent = 12.0;

class AccountBalancesTray extends StatelessWidget {
  const AccountBalancesTray({
    super.key,
    required this.rows,
    required this.onChoose,
  });

  final List<OverviewBalanceRow> rows;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (rows.isEmpty) {
      content = AccountBalancesEmpty(onChoose: onChoose);
    } else {
      content = AccountBalancesRows(rows: rows, onChoose: onChoose);
    }
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(title: overviewAccountBalancesTitle, child: content),
    );
  }
}

class AccountBalancesEmpty extends StatelessWidget {
  const AccountBalancesEmpty({super.key, required this.onChoose});

  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final link = OverviewLinkAction(
      label: overviewAccountBalancesChooseLink,
      onPressed: onChoose,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [const OverviewEmptyCopy(overviewAccountBalancesEmpty), link],
    );
  }
}

class AccountBalancesRows extends StatelessWidget {
  const AccountBalancesRows({
    super.key,
    required this.rows,
    required this.onChoose,
  });

  final List<OverviewBalanceRow> rows;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final lines = [
      for (final (index, row) in rows.indexed)
        OverviewRowFrame(
          isLast: index == rows.length - 1,
          child: AccountBalanceRow(row: row),
        ),
    ];
    final link = OverviewLinkAction(
      label: overviewAccountBalancesChangeLink,
      onPressed: onChoose,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [...lines, link],
    );
  }
}

class AccountBalanceRow extends StatelessWidget {
  const AccountBalanceRow({super.key, required this.row});

  final OverviewBalanceRow row;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final name = Text(
      row.name,
      style: text.body.copyWith(fontWeight: SpendWiseText.semibold),
      maxLines: userNameMaxLines,
      overflow: TextOverflow.ellipsis,
    );
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: name),
        const SizedBox(width: _labelGap),
        Text(row.total, style: text.small),
      ],
    );
    final breakdown = row.breakdown;
    if (breakdown == null) return header;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: _lineGap),
        AccountBalanceBreakdown(breakdown: breakdown),
      ],
    );
  }
}

class AccountBalanceBreakdown extends StatelessWidget {
  const AccountBalanceBreakdown({super.key, required this.breakdown});

  final OverviewBalanceBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final lines = [
      for (final line in breakdown.lines) AccountBalanceLine(line: line),
    ];
    final note = OverviewEmptyCopy(breakdown.note);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: _breakdownIndent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...lines,
          const SizedBox(height: _lineGap),
          note,
        ],
      ),
    );
  }
}

class AccountBalanceLine extends StatelessWidget {
  const AccountBalanceLine({super.key, required this.line});

  final OverviewBalanceLine line;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final label = Text(
      line.label,
      style: text.caption.copyWith(color: colors.subtext),
    );
    final amount = Text(
      line.amount,
      style: text.caption.copyWith(color: colors.subtext),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: label),
        const SizedBox(width: _labelGap),
        amount,
      ],
    );
  }
}
