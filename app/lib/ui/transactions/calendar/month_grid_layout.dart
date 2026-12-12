import 'package:flutter/material.dart';

import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/transactions/calendar/calendar_dates.dart';

typedef MonthGridCellBuilder = Widget Function(DateTime? day);

const monthGridCellHeight = 40.0;
const monthGridCellGap = 4.0;
const _weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const _weekdayHeaderBottomGap = 6.0;
const _legendSwatchLabelGap = 6.0;

class MonthGridWeekdayHeader extends StatelessWidget {
  const MonthGridWeekdayHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    return Padding(
      padding: const EdgeInsets.only(bottom: _weekdayHeaderBottomGap),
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

class MonthGridLegendItem extends StatelessWidget {
  const MonthGridLegendItem({
    super.key,
    required this.label,
    required this.swatch,
  });

  final String label;
  final Widget swatch;

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: _legendSwatchLabelGap),
        Text(label, style: style),
      ],
    );
  }
}

class MonthGridLayout extends StatelessWidget {
  const MonthGridLayout({
    super.key,
    required this.month,
    required this.cellBuilder,
  });

  final DateTime month;
  final MonthGridCellBuilder cellBuilder;

  @override
  Widget build(BuildContext context) {
    final weeks = mondayStartWeeks(month);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, week) in weeks.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : monthGridCellGap),
            child: _WeekRow(week: week, cellBuilder: cellBuilder),
          ),
      ],
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.week, required this.cellBuilder});

  final List<DateTime?> week;
  final MonthGridCellBuilder cellBuilder;

  @override
  Widget build(BuildContext context) {
    final slots = [
      for (final (index, day) in week.indexed)
        _CellSlot(isFirst: index == 0, child: cellBuilder(day)),
    ];
    return SizedBox(
      height: monthGridCellHeight,
      child: Row(children: slots),
    );
  }
}

class _CellSlot extends StatelessWidget {
  const _CellSlot({required this.isFirst, required this.child});

  final bool isFirst;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final gap = isFirst ? 0.0 : monthGridCellGap;
    return Expanded(
      child: Padding(
        padding: EdgeInsets.only(left: gap),
        child: child,
      ),
    );
  }
}
