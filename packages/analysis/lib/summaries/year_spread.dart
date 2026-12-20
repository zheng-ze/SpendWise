import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class YearSlot extends Equatable {
  const YearSlot({
    required this.year,
    required this.window,
    required this.total,
    required this.itemCount,
  });

  final int year;

  final DateRange window;

  final Decimal total;

  final int itemCount;

  @override
  List<Object?> get props => [year, window, total, itemCount];
}

class YearSpread extends Equatable {
  const YearSpread({
    required this.endYear,
    required this.kind,
    required this.currentYear,
    required this.earliestSpreadEndYear,
    required this.slots,
  });

  final int endYear;

  final CategoryKind kind;

  final int currentYear;

  final int earliestSpreadEndYear;

  final List<YearSlot> slots;

  DateRange get wholeWindow {
    final first = slots.firstOrNull;
    final last = slots.lastOrNull;
    if (first == null || last == null) {
      final empty = DateTime.utc(endYear);
      return DateRange(empty, empty);
    }
    return DateRange(first.window.start, last.window.end);
  }

  @override
  List<Object?> get props => [
    endYear,
    kind,
    currentYear,
    earliestSpreadEndYear,
    slots,
  ];
}

YearSpread yearSpread({
  required Iterable<AnalysisItem> items,
  required int endYear,
  required CategoryKind kind,
  required DateTime? firstRecordMonth,
  required DateTime today,
}) {
  final currentYear = startOfDayUtc(today).year;
  final earliestSpreadEndYear = _earliestEnd(
    firstRecordYear: firstRecordMonth?.year,
    currentYear: currentYear,
  );
  final ofKind = items.where((item) => item.kind == kind).toList();
  final slots = <YearSlot>[];
  for (var year = endYear - 2; year <= endYear; year++) {
    final window = DateRange(
      DateTime.utc(year, 1, 1),
      DateTime.utc(year + 1, 1, 1),
    );
    var total = Decimal.zero;
    var count = 0;
    for (final item in ofKind) {
      if (!window.contains(item.date)) continue;
      total += item.amount;
      count++;
    }
    slots.add(
      YearSlot(year: year, window: window, total: total, itemCount: count),
    );
  }
  return YearSpread(
    endYear: endYear,
    kind: kind,
    currentYear: currentYear,
    earliestSpreadEndYear: earliestSpreadEndYear,
    slots: List.unmodifiable(slots),
  );
}

int _earliestEnd({required int? firstRecordYear, required int currentYear}) {
  if (firstRecordYear == null || firstRecordYear > currentYear) {
    return currentYear;
  }
  final back = 3 * ((currentYear - firstRecordYear) ~/ 3);
  return currentYear - back;
}
