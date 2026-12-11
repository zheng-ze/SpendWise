import 'package:flutter/material.dart';

import 'package:spendwise/ui/transactions/calendar/calendar_dates.dart';

typedef MonthGridCellBuilder = Widget Function(DateTime? day);

const monthGridCellHeight = 40.0;
const monthGridCellGap = 4.0;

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
