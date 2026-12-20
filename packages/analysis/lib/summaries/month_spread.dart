import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class MonthSlot extends Equatable {
  const MonthSlot({
    required this.month,
    required this.window,
    required this.total,
    required this.itemCount,
  });

  final DateTime month;

  final DateRange window;

  final Decimal total;

  final int itemCount;

  @override
  List<Object?> get props => [month, window, total, itemCount];
}

class MonthSpread extends Equatable {
  const MonthSpread({
    required this.endMonth,
    required this.kind,
    required this.currentMonth,
    required this.earliestSpreadEndMonth,
    required this.slots,
  });

  final DateTime endMonth;

  final CategoryKind kind;

  final DateTime currentMonth;

  final DateTime earliestSpreadEndMonth;

  final List<MonthSlot> slots;

  DateRange get wholeWindow {
    final first = slots.firstOrNull;
    final last = slots.lastOrNull;
    if (first == null || last == null) return DateRange(endMonth, endMonth);
    return DateRange(first.window.start, last.window.end);
  }

  @override
  List<Object?> get props => [
    endMonth,
    kind,
    currentMonth,
    earliestSpreadEndMonth,
    slots,
  ];
}

MonthSpread monthSpread({
  required Iterable<AnalysisItem> items,
  required DateTime endMonth,
  required CategoryKind kind,
  required DateTime? firstRecordMonth,
  required DateTime today,
}) {
  final end = monthWindow(endMonth).start;
  final day = startOfDayUtc(today);
  final currentMonth = monthWindow(day).start;
  final earliestSpreadEndMonth = _earliestEnd(
    firstRecordMonth: firstRecordMonth,
    currentMonth: currentMonth,
  );
  final ofKind = items.where((item) => item.kind == kind).toList();
  final slots = <MonthSlot>[];
  for (var back = 11; back >= 0; back--) {
    final month = DateTime.utc(end.year, end.month - back, 1);
    final window = monthWindow(month);
    var total = Decimal.zero;
    var count = 0;
    for (final item in ofKind) {
      if (!window.contains(item.date)) continue;
      total += item.amount;
      count++;
    }
    slots.add(
      MonthSlot(month: month, window: window, total: total, itemCount: count),
    );
  }
  return MonthSpread(
    endMonth: end,
    kind: kind,
    currentMonth: currentMonth,
    earliestSpreadEndMonth: earliestSpreadEndMonth,
    slots: List.unmodifiable(slots),
  );
}

DateTime _earliestEnd({
  required DateTime? firstRecordMonth,
  required DateTime currentMonth,
}) {
  if (firstRecordMonth == null || firstRecordMonth.isAfter(currentMonth)) {
    return currentMonth;
  }
  final distance =
      (currentMonth.year - firstRecordMonth.year) * 12 +
      (currentMonth.month - firstRecordMonth.month);
  final back = 12 * (distance ~/ 12);
  return DateTime.utc(currentMonth.year, currentMonth.month - back, 1);
}
