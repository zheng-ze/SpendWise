import 'package:domain/domain.dart';
import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/transactions/calendar/money_calendar_cells.dart';
import 'package:spendwise/ui/transactions/calendar/month_grid_layout.dart';

// MARK: - Constants
const historyMoneyCalendarKey = Key('history-money-calendar');

const _title = 'Money calendar';
const _weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const _spendLegendLabel = 'Spend intensity';
const _incomeLegendLabel = 'Income';
const _todayLegendLabel = 'Today';
const _amountLegendLabel = 'Amount: day net';
const _spentLabel = 'Spent';
const _incomeLabel = 'Income';
const _netLabel = 'Net';

const _spendLevelOpacities = [0.0, 0.18, 0.34, 0.5, 0.68];
const _headerBottomGap = 6.0;
const _legendTopGap = 10.0;
const _legendRunSpacing = 6.0;
const _legendGap = 14.0;
const _swatchLabelGap = 6.0;
const _swatchSize = 12.0;
const _swatchRadius = 4.0;
const _cellRadius = 8.0;
const _todayOutlineWidth = 2.0;
const _cellPadding = 2.0;
const _dotSize = 6.0;
const _dotInset = 3.0;
const _footerTopGap = 12.0;
const _footerLabelGap = 2.0;
const _legendAmountSample = '12';
const _transparent = Colors.transparent;

// MARK: - HistoryMoneyCalendarCard
class HistoryMoneyCalendarCard extends StatelessWidget {
  const HistoryMoneyCalendarCard({
    super.key = historyMoneyCalendarKey,
    required this.month,
    required this.cells,
    required this.spent,
    required this.income,
    required this.net,
  });

  final DateTime month;
  final List<MoneyCalendarCell> cells;
  final Decimal spent;
  final Decimal income;
  final Decimal net;

  @override
  Widget build(BuildContext context) {
    final aside = Text(
      formatMonthName(month),
      style: context.text.caption.copyWith(color: context.colors.subtext),
    );
    final byDay = {for (final cell in cells) cell.date.day: cell};
    Widget cellFor(DateTime? day) {
      final cell = day == null ? null : byDay[day.day];
      if (cell == null) return const SizedBox.shrink();
      return _MoneyDayCell(cell: cell);
    }

    return Tray(
      title: _title,
      trailing: aside,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _WeekdayHeader(),
          MonthGridLayout(month: month, cellBuilder: cellFor),
          const _Legend(),
          _Footer(spent: spent, income: income, net: net),
        ],
      ),
    );
  }
}

// MARK: - Grid
class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    return Padding(
      padding: const EdgeInsets.only(bottom: _headerBottomGap),
      child: Row(
        children: [
          for (final label in _weekdayLabels)
            Expanded(
              child: Center(child: Text(label, style: style)),
            ),
        ],
      ),
    );
  }
}

Color _spendTint(BuildContext context, int level) {
  if (level <= 0) return _transparent;
  final index = level.clamp(0, spendIntensityLevels);
  return context.colors.action.withValues(alpha: _spendLevelOpacities[index]);
}

class _MoneyDayCell extends StatelessWidget {
  const _MoneyDayCell({required this.cell});

  final MoneyCalendarCell cell;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final net = cell.net;
    final outline = cell.isToday
        ? BorderSide(color: colors.action, width: _todayOutlineWidth)
        : BorderSide.none;
    final decoration = ShapeDecoration(
      color: _spendTint(context, cell.spendLevel),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cellRadius),
        side: outline,
      ),
    );
    final dayLabel = Text(
      '${cell.date.day}',
      style: context.text.caption.copyWith(color: colors.text),
    );
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        dayLabel,
        if (net != null) _CellNet(net: net),
      ],
    );
    final lines = FittedBox(fit: BoxFit.scaleDown, child: column);
    final dot = Positioned(
      top: _dotInset,
      right: _dotInset,
      child: const _IncomeDot(),
    );
    return DecoratedBox(
      decoration: decoration,
      child: Padding(
        padding: const EdgeInsets.all(_cellPadding),
        child: Stack(
          alignment: Alignment.center,
          children: [lines, if (cell.hasIncome) dot],
        ),
      ),
    );
  }
}

class _CellNet extends StatelessWidget {
  const _CellNet({required this.net});

  final Decimal net;

  @override
  Widget build(BuildContext context) {
    final text = formatWholeAmount(net);
    final color = AmountStyle.of(context, signedValue: net).color;
    final style = context.text.caption.copyWith(color: color);
    return Text(text, style: style);
  }
}

class _IncomeDot extends StatelessWidget {
  const _IncomeDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _dotSize,
      height: _dotSize,
      decoration: BoxDecoration(
        color: context.colors.income,
        shape: BoxShape.circle,
      ),
    );
  }
}

// MARK: - Legend
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = context.text.caption.copyWith(color: colors.subtext);
    final spend = _LegendItem(
      label: _spendLegendLabel,
      swatch: const _SpendSwatches(),
    );
    final income = _LegendItem(
      label: _incomeLegendLabel,
      swatch: const _IncomeDot(),
    );
    final today = _LegendItem(
      label: _todayLegendLabel,
      swatch: _Swatch(
        fill: _transparent,
        border: BorderSide(color: colors.action, width: _todayOutlineWidth),
      ),
    );
    final amount = _LegendItem(
      label: _amountLegendLabel,
      swatch: Text(_legendAmountSample, style: style),
    );
    return Padding(
      padding: const EdgeInsets.only(top: _legendTopGap),
      child: Wrap(
        spacing: _legendGap,
        runSpacing: _legendRunSpacing,
        children: [spend, income, today, amount],
      ),
    );
  }
}

class _SpendSwatches extends StatelessWidget {
  const _SpendSwatches();

  @override
  Widget build(BuildContext context) {
    final swatches = [
      for (var level = 1; level <= spendIntensityLevels; level++)
        _Swatch(fill: _spendTint(context, level)),
    ];
    return Row(mainAxisSize: MainAxisSize.min, children: swatches);
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.label, required this.swatch});

  final String label;
  final Widget swatch;

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: _swatchLabelGap),
        Text(label, style: style),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.fill, this.border});

  final Color fill;
  final BorderSide? border;

  @override
  Widget build(BuildContext context) {
    final border = this.border;
    return Container(
      width: _swatchSize,
      height: _swatchSize,
      decoration: BoxDecoration(
        color: fill,
        border: border == null ? null : Border.fromBorderSide(border),
        borderRadius: BorderRadius.circular(_swatchRadius),
      ),
    );
  }
}

// MARK: - Footer
class _Footer extends StatelessWidget {
  const _Footer({required this.spent, required this.income, required this.net});

  final Decimal spent;
  final Decimal income;
  final Decimal net;

  @override
  Widget build(BuildContext context) {
    final spentFigure = AmountText.formatted(
      text: formatMoney(spent, symbol: false),
      kind: AmountKind.expense,
    );
    final incomeFigure = AmountText.formatted(
      text: formatMoney(income, symbol: false),
      kind: AmountKind.income,
    );
    final netFigure = AmountText.formatted(
      text: formatSignedMoney(net, symbol: false),
      kind: amountKindOfSign(net),
    );
    return Padding(
      padding: const EdgeInsets.only(top: _footerTopGap),
      child: Row(
        children: [
          Expanded(
            child: _FooterStat(label: _spentLabel, figure: spentFigure),
          ),
          Expanded(
            child: _FooterStat(label: _incomeLabel, figure: incomeFigure),
          ),
          Expanded(
            child: _FooterStat(label: _netLabel, figure: netFigure),
          ),
        ],
      ),
    );
  }
}

class _FooterStat extends StatelessWidget {
  const _FooterStat({required this.label, required this.figure});

  final String label;
  final Widget figure;

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: style),
        const SizedBox(height: _footerLabelGap),
        figure,
      ],
    );
  }
}
