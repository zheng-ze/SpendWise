import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/charts/share_bar.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/format/text_measure.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_view_state.dart';
import 'package:spendwise/ui/transactions/top_categories_section.dart';

const _spentLabel = 'Spent';
const _incomeLabel = 'Income';
const _shareBarThickness = 3.0;
const _columnGap = 8.0;
const _nameBarGap = 5.0;
const _barCaptionGap = 4.0;
const _headerBottomGap = 6.0;
const _rowVerticalPadding = 10.0;
const _stackedLineGap = 2.0;
const _minNameWidth = 96.0;
const _sharePercentFractionDigits = 1;
const _shareCaptionSuffix = '% of spending';

class HistoryByAccountTile extends StatelessWidget {
  const HistoryByAccountTile({super.key, required this.rows});

  final List<AccountActivityRow> rows;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = _ColumnWidths.measure(context, rows);
        final twoColumns = columns.fitsBeside(constraints.maxWidth);
        final header = twoColumns
            ? _ColumnsHeader(columns: columns)
            : const SizedBox.shrink();
        final lastIndex = rows.length - 1;
        final views = [
          for (var i = 0; i < rows.length; i++)
            _AccountRow(
              row: rows[i],
              columns: columns,
              twoColumns: twoColumns,
              showsDivider: i < lastIndex,
            ),
        ];
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [header, ...views],
        );
      },
    );
  }
}

class _ColumnWidths {
  const _ColumnWidths({required this.spent, required this.income});

  factory _ColumnWidths.measure(
    BuildContext context,
    List<AccountActivityRow> rows,
  ) {
    final captionStyle = context.text.caption;
    final amountStyle = context.text.small;
    var spent = historyTextWidth(context, _spentLabel, captionStyle);
    var income = historyTextWidth(context, _incomeLabel, captionStyle);
    for (final row in rows) {
      final spentText = _spentText(row);
      final incomeText = _incomeText(row);
      spent = math.max(
        spent,
        historyTextWidth(context, spentText, amountStyle),
      );
      income = math.max(
        income,
        historyTextWidth(context, incomeText, amountStyle),
      );
    }
    return _ColumnWidths(spent: spent, income: income);
  }

  final double spent;
  final double income;

  bool fitsBeside(double availableWidth) {
    final required = _minNameWidth + spent + income + _columnGap * 2;
    return required <= availableWidth;
  }
}

String _spentText(AccountActivityRow row) {
  final amount = -row.spent;
  return formatSignedMoney(
    amount,
    kind: amountKindOfSign(amount),
    symbol: false,
  );
}

String _incomeText(AccountActivityRow row) {
  return formatSignedMoney(
    row.income,
    kind: amountKindOfSign(row.income),
    symbol: false,
  );
}

class _ColumnsHeader extends StatelessWidget {
  const _ColumnsHeader({required this.columns});

  final _ColumnWidths columns;

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    final spent = SizedBox(
      width: columns.spent,
      child: Text(_spentLabel, textAlign: TextAlign.end, style: style),
    );
    final income = SizedBox(
      width: columns.income,
      child: Text(_incomeLabel, textAlign: TextAlign.end, style: style),
    );
    final row = Row(
      spacing: _columnGap,
      children: [const Spacer(), spent, income],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: _headerBottomGap),
      child: row,
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.row,
    required this.columns,
    required this.twoColumns,
    required this.showsDivider,
  });

  final AccountActivityRow row;
  final _ColumnWidths columns;
  final bool twoColumns;
  final bool showsDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final name = Text(
      row.name,
      style: text.body.copyWith(fontWeight: SpendWiseText.semibold),
      maxLines: userNameMaxLines,
      overflow: TextOverflow.ellipsis,
    );
    final figures = twoColumns
        ? _BesideFigures(row: row, columns: columns, name: name)
        : _StackedFigures(row: row, name: name);
    final bar = ShareBar(
      ratio: topCategoryShareFraction(row.sharePercent),
      color: colors.action,
      thickness: _shareBarThickness,
    );
    final share = formatFixedPercent(
      row.sharePercent,
      fractionDigits: _sharePercentFractionDigits,
    );
    final shareCaption = '$share$_shareCaptionSuffix';
    final caption = Text(
      shareCaption,
      style: text.caption.copyWith(color: colors.subtext),
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        figures,
        const SizedBox(height: _nameBarGap),
        bar,
        const SizedBox(height: _barCaptionGap),
        caption,
      ],
    );
    final border = showsDivider ? bottomEdgeBorder(colors) : null;
    return DecoratedBox(
      decoration: BoxDecoration(border: border),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _rowVerticalPadding),
        child: content,
      ),
    );
  }
}

class _BesideFigures extends StatelessWidget {
  const _BesideFigures({
    required this.row,
    required this.columns,
    required this.name,
  });

  final AccountActivityRow row;
  final _ColumnWidths columns;
  final Widget name;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: _columnGap,
      children: [
        Expanded(child: name),
        _AmountColumn(width: columns.spent, amount: -row.spent),
        _AmountColumn(width: columns.income, amount: row.income),
      ],
    );
  }
}

class _AmountColumn extends StatelessWidget {
  const _AmountColumn({required this.width, required this.amount});

  final double width;
  final Decimal amount;

  @override
  Widget build(BuildContext context) {
    final figure = AmountText(amount: amount, kind: amountKindOfSign(amount));
    final guard = FittedBox(fit: BoxFit.scaleDown, child: figure);
    return SizedBox(
      width: width,
      child: Align(alignment: AlignmentDirectional.centerEnd, child: guard),
    );
  }
}

class _StackedFigures extends StatelessWidget {
  const _StackedFigures({required this.row, required this.name});

  final AccountActivityRow row;
  final Widget name;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: _stackedLineGap,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        name,
        _StackedLine(label: _spentLabel, amount: -row.spent),
        _StackedLine(label: _incomeLabel, amount: row.income),
      ],
    );
  }
}

class _StackedLine extends StatelessWidget {
  const _StackedLine({required this.label, required this.amount});

  final String label;
  final Decimal amount;

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    final figure = AmountText(amount: amount, kind: amountKindOfSign(amount));
    final guard = FittedBox(fit: BoxFit.scaleDown, child: figure);
    return Row(
      spacing: _columnGap,
      children: [
        Expanded(child: Text(label, style: style)),
        Flexible(child: guard),
      ],
    );
  }
}
