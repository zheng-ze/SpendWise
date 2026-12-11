import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/lists/medallion_row.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/transactions/calendar/calendar_dates.dart';
import 'package:spendwise/ui/transactions/calendar/history_calendar_view_model.dart';
import 'package:spendwise/ui/transactions/calendar/history_calendar_view_state.dart';
import 'package:spendwise/ui/transactions/calendar/month_grid_layout.dart';
import 'package:spendwise/ui/transactions/daily_list/day_sections.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';
import 'package:spendwise/ui/transactions/top_categories_section.dart';

// MARK: - Constants
const historyCalendarErrorMessage = "Couldn't load your calendar";
const historyCalendarEmptyDayCopy = 'Nothing on this day';

final DateFormat _dayKeyFormat = DateFormat('yyyy-MM-dd');

Key historyCalendarDayKey(DateTime day) =>
    Key('history-calendar-day-${_dayKeyFormat.format(day)}');

const _weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const _recordedLegendLabel = 'Recorded';
const _planLegendLabel = 'Plan';
const _planRowCaption = 'Plan';
const _nextPlanPrefix = 'Next plan: ';
const _entryIcon = Icons.receipt_long_outlined;
const _planIcon = Icons.event_repeat_outlined;
const _trayTopGap = 10.0;
const _headerBottomGap = 6.0;
const _legendTopGap = 10.0;
const _legendGap = 16.0;
const _swatchLabelGap = 6.0;
const _swatchSize = 12.0;
const _swatchRadius = 4.0;
const _cellRadius = 10.0;
const _todayOutlineWidth = 2.0;
const _selectedRingWidth = 2.0;
const _selectedRingInset = 3.0;
const _planDotSize = 5.0;
const _planDotBottomGap = 4.0;
const _rowVerticalPadding = 7.0;
const _amountMaxWidth = 120.0;
const _nextPlanTopGap = 10.0;
const _emptyDayPadding = 8.0;
const _skeletonLines = 4;
const _transparent = Colors.transparent;

// MARK: - HistoryCalendarView
class HistoryCalendarView extends ConsumerWidget {
  const HistoryCalendarView({
    super.key,
    required this.month,
    required this.selectedDay,
    required this.daySections,
    required this.onSelectDay,
    required this.onOpenEntry,
  });

  final DateTime month;
  final DateTime? selectedDay;
  final List<DaySection> daySections;
  final ValueChanged<DateTime> onSelectDay;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = historyCalendarViewModelProvider(
      HistoryCalendarKey.forMonth(month),
    );
    final state = ref.watch(provider).value;
    final retry = ref.read(provider.notifier).retry;
    final today = ref.watch(todayProvider);

    return switch (state) {
      null || HistoryCalendarPending() => const _CalendarTray(
        child: LoadingSkeleton(lines: _skeletonLines),
      ),
      HistoryCalendarFailed() => _CalendarTray(
        child: LoadErrorView.box(
          message: historyCalendarErrorMessage,
          onRetry: retry,
        ),
      ),
      HistoryCalendarReady(month: final data) => _CalendarReady(
        month: month,
        data: data,
        day: selectedCalendarDay(month, today, selectedDay),
        today: startOfDayUtc(today),
        daySections: daySections,
        onSelectDay: onSelectDay,
        onOpenEntry: onOpenEntry,
      ),
    };
  }
}

// MARK: - Tray
class _CalendarTray extends StatelessWidget {
  const _CalendarTray({required this.child, this.title, this.trailing});

  final Widget child;
  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: historyPageHorizontalInset,
        top: _trayTopGap,
        right: historyPageHorizontalInset,
      ),
      child: Tray(title: title, trailing: trailing, child: child),
    );
  }
}

// MARK: - Ready
class _CalendarReady extends StatelessWidget {
  const _CalendarReady({
    required this.month,
    required this.data,
    required this.day,
    required this.today,
    required this.daySections,
    required this.onSelectDay,
    required this.onOpenEntry,
  });

  final DateTime month;
  final HistoryCalendarMonth data;
  final DateTime day;
  final DateTime today;
  final List<DaySection> daySections;
  final ValueChanged<DateTime> onSelectDay;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context) {
    final grid = _CalendarGrid(
      month: month,
      data: data,
      selected: day,
      today: today,
      onSelectDay: onSelectDay,
    );
    final section = daySections
        .where((section) => startOfDayUtc(section.date) == day)
        .firstOrNull;
    final net = section == null ? null : section.income - section.expenses;
    final dayCard = _CalendarTray(
      title: formatEntryDate(day),
      trailing: net == null ? null : _NetAmount(value: net),
      child: _SelectedDayContent(
        content: data.days[day],
        section: section,
        onOpenEntry: onOpenEntry,
      ),
    );
    final nextPlan = data.nextPlan;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CalendarTray(child: grid),
        dayCard,
        if (nextPlan != null) _NextPlanLine(plan: nextPlan),
      ],
    );
  }
}

// MARK: - Grid
class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.month,
    required this.data,
    required this.selected,
    required this.today,
    required this.onSelectDay,
  });

  final DateTime month;
  final HistoryCalendarMonth data;
  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    Widget cellFor(DateTime? day) {
      if (day == null) return const SizedBox.shrink();
      return _DayCell(
        day: day,
        isRecorded: data.recordedDays.contains(day),
        isPlan: data.planDays.contains(day),
        isToday: day == today,
        isSelected: day == selected,
        onTap: () => onSelectDay(day),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _WeekdayHeader(),
        MonthGridLayout(month: month, cellBuilder: cellFor),
        const _Legend(),
      ],
    );
  }
}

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

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isRecorded,
    required this.isPlan,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime day;
  final bool isRecorded;
  final bool isPlan;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fill = isRecorded ? colors.action : _transparent;
    final textColor = isRecorded ? colors.onAction : colors.text;
    final outline = isToday
        ? BorderSide(color: colors.action, width: _todayOutlineWidth)
        : BorderSide.none;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_cellRadius),
      side: outline,
    );
    final label = Text(
      '${day.day}',
      style: context.text.body.copyWith(color: textColor),
    );
    final ringColor = isRecorded ? colors.onAction : colors.text;
    final layers = [
      Center(child: label),
      if (isSelected) _SelectedRing(color: ringColor),
      if (isPlan) _PlanDot(color: colors.notice),
    ];
    return Material(
      key: historyCalendarDayKey(day),
      color: fill,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Stack(fit: StackFit.expand, children: layers),
      ),
    );
  }
}

class _SelectedRing extends StatelessWidget {
  const _SelectedRing({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final ring = DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: color, width: _selectedRingWidth),
        borderRadius: BorderRadius.circular(_cellRadius - _selectedRingInset),
      ),
    );
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.all(_selectedRingInset),
        child: ring,
      ),
    );
  }
}

class _PlanDot extends StatelessWidget {
  const _PlanDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final dot = DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: const SizedBox.square(dimension: _planDotSize),
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: _planDotBottomGap),
        child: dot,
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final recorded = _LegendItem(
      label: _recordedLegendLabel,
      swatch: _LegendSwatch(fill: colors.action, shape: BoxShape.rectangle),
    );
    final plan = _LegendItem(
      label: _planLegendLabel,
      swatch: _LegendSwatch(fill: colors.notice, shape: BoxShape.circle),
    );
    return Padding(
      padding: const EdgeInsets.only(top: _legendTopGap),
      child: Wrap(spacing: _legendGap, children: [recorded, plan]),
    );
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

class _LegendSwatch extends StatelessWidget {
  const _LegendSwatch({required this.fill, required this.shape});

  final Color fill;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) {
    final radius = shape == BoxShape.circle
        ? null
        : BorderRadius.circular(_swatchRadius);
    return Container(
      width: _swatchSize,
      height: _swatchSize,
      decoration: BoxDecoration(
        color: fill,
        shape: shape,
        borderRadius: radius,
      ),
    );
  }
}

// MARK: - Selected day
class _SelectedDayContent extends StatelessWidget {
  const _SelectedDayContent({
    required this.content,
    required this.section,
    required this.onOpenEntry,
  });

  final HistoryCalendarDay? content;
  final DaySection? section;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context) {
    final entries = content?.entries ?? const <HistoryCalendarEntryRow>[];
    final plans = content?.plans ?? const <HistoryCalendarPlanRow>[];
    if (entries.isEmpty && plans.isEmpty) return const _EmptyDay();

    final kinds = {
      for (final row in section?.rows ?? const <TransactionRow>[])
        row.id: row.amountKind,
    };
    final rowCount = entries.length + plans.length;
    final entryRows = [
      for (final (index, entry) in entries.indexed)
        _EntryRow(
          row: entry,
          kind: kinds[entry.entryId] ?? amountKindOfSign(entry.amount),
          isLast: index == rowCount - 1,
          onOpenEntry: onOpenEntry,
        ),
    ];
    final planRows = [
      for (final (index, plan) in plans.indexed)
        _RowFrame(
          isLast: entries.length + index == rowCount - 1,
          child: _PlanRowContent(row: plan),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [...entryRows, ...planRows],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.row,
    required this.kind,
    required this.isLast,
    required this.onOpenEntry,
  });

  final HistoryCalendarEntryRow row;
  final AmountKind kind;
  final bool isLast;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context) {
    final content = _EntryRowContent(row: row, kind: kind);
    return _RowFrame(
      isLast: isLast,
      child: InkWell(onTap: () => onOpenEntry(row.entryId), child: content),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay();

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: _emptyDayPadding),
      child: Text(historyCalendarEmptyDayCopy, style: style),
    );
  }
}

class _RowFrame extends StatelessWidget {
  const _RowFrame({required this.isLast, required this.child});

  final bool isLast;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final divider = edgeSide(context.colors);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: _rowVerticalPadding),
      decoration: isLast
          ? null
          : BoxDecoration(border: Border(bottom: divider)),
      child: child,
    );
  }
}

class _EntryRowContent extends StatelessWidget {
  const _EntryRowContent({required this.row, required this.kind});

  final HistoryCalendarEntryRow row;
  final AmountKind kind;

  @override
  Widget build(BuildContext context) {
    final figure = AmountText(amount: row.amount, kind: kind);
    final guard = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _amountMaxWidth),
      child: FittedBox(fit: BoxFit.scaleDown, child: figure),
    );
    return MedallionRow(
      icon: _entryIcon,
      title: row.title,
      subtitle: row.caption,
      trailing: guard,
    );
  }
}

class _PlanRowContent extends StatelessWidget {
  const _PlanRowContent({required this.row});

  final HistoryCalendarPlanRow row;

  @override
  Widget build(BuildContext context) {
    final style = context.text.small.copyWith(color: context.colors.subtext);
    final figure = Text(formatMoney(row.amount, symbol: false), style: style);
    final guard = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _amountMaxWidth),
      child: FittedBox(fit: BoxFit.scaleDown, child: figure),
    );
    return MedallionRow(
      icon: _planIcon,
      title: row.name,
      subtitle: _planRowCaption,
      trailing: guard,
    );
  }
}

class _NetAmount extends StatelessWidget {
  const _NetAmount({required this.value});

  final Decimal value;

  @override
  Widget build(BuildContext context) {
    return AmountText.formatted(
      text: formatMoney(value, symbol: false),
      kind: amountKindOfSign(value),
    );
  }
}

// MARK: - Next plan
class _NextPlanLine extends StatelessWidget {
  const _NextPlanLine({required this.plan});

  final HistoryCalendarPlanRow plan;

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    final date = formatEntryDate(plan.date);
    final amount = formatMoney(plan.amount, symbol: false);
    return Padding(
      padding: const EdgeInsets.only(
        left: historyPageHorizontalInset,
        top: _nextPlanTopGap,
        right: historyPageHorizontalInset,
      ),
      child: Text(
        '$_nextPlanPrefix${plan.name} on $date, $amount.',
        style: style,
      ),
    );
  }
}
