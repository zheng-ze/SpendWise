import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

class HistoryCalendarKey extends Equatable {
  const HistoryCalendarKey._({required this.month});

  factory HistoryCalendarKey.forMonth(DateTime date) =>
      HistoryCalendarKey._(month: startOfMonthUtc(date));

  final DateTime month;

  @override
  List<Object?> get props => [month];
}

@immutable
class HistoryCalendarMonth extends Equatable {
  HistoryCalendarMonth({
    required Set<DateTime> recordedDays,
    required Set<DateTime> planDays,
    required Map<DateTime, HistoryCalendarDay> days,
    required this.nextPlan,
  }) : recordedDays = Set.unmodifiable(recordedDays),
       planDays = Set.unmodifiable(planDays),
       days = Map.unmodifiable(days);

  final Set<DateTime> recordedDays;
  final Set<DateTime> planDays;
  final Map<DateTime, HistoryCalendarDay> days;
  final HistoryCalendarPlanRow? nextPlan;

  @override
  List<Object?> get props => [recordedDays, planDays, days, nextPlan];
}

class HistoryCalendarDay extends Equatable {
  HistoryCalendarDay({
    required List<HistoryCalendarEntryRow> entries,
    required List<HistoryCalendarPlanRow> plans,
  }) : entries = List.unmodifiable(entries),
       plans = List.unmodifiable(plans);

  final List<HistoryCalendarEntryRow> entries;
  final List<HistoryCalendarPlanRow> plans;

  @override
  List<Object?> get props => [entries, plans];
}

class HistoryCalendarEntryRow extends Equatable {
  HistoryCalendarEntryRow({
    required String entryId,
    required this.title,
    required this.caption,
    required this.amount,
  }) : entryId = normalizedID(entryId);

  final String entryId;
  final String title;
  final String caption;
  final Decimal amount;

  @override
  List<Object?> get props => [entryId, title, caption, amount];
}

class HistoryCalendarPlanRow extends Equatable {
  const HistoryCalendarPlanRow({
    required this.date,
    required this.name,
    required this.amount,
  });

  final DateTime date;
  final String name;
  final Decimal amount;

  @override
  List<Object?> get props => [date, name, amount];
}
