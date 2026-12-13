import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

@immutable
class HistoryCalendarKey {
  const HistoryCalendarKey._({required this.month});

  factory HistoryCalendarKey.forMonth(DateTime date) =>
      HistoryCalendarKey._(month: startOfMonthUtc(date));

  final DateTime month;

  @override
  bool operator ==(Object other) =>
      other is HistoryCalendarKey && other.month == month;

  @override
  int get hashCode => month.hashCode;
}

sealed class HistoryCalendarViewState {
  const HistoryCalendarViewState();
}

@immutable
final class HistoryCalendarPending extends HistoryCalendarViewState {
  const HistoryCalendarPending();

  @override
  bool operator ==(Object other) => other is HistoryCalendarPending;

  @override
  int get hashCode => (HistoryCalendarPending).hashCode;
}

@immutable
final class HistoryCalendarFailed extends HistoryCalendarViewState {
  const HistoryCalendarFailed();

  @override
  bool operator ==(Object other) => other is HistoryCalendarFailed;

  @override
  int get hashCode => (HistoryCalendarFailed).hashCode;
}

@immutable
final class HistoryCalendarReady extends HistoryCalendarViewState {
  const HistoryCalendarReady(this.month);

  final HistoryCalendarMonth month;

  @override
  bool operator ==(Object other) =>
      other is HistoryCalendarReady && other.month == month;

  @override
  int get hashCode => month.hashCode;
}

@immutable
class HistoryCalendarMonth {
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
  bool operator ==(Object other) =>
      other is HistoryCalendarMonth &&
      setEquals(other.recordedDays, recordedDays) &&
      setEquals(other.planDays, planDays) &&
      mapEquals(other.days, days) &&
      other.nextPlan == nextPlan;

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(recordedDays),
    Object.hashAllUnordered(planDays),
    Object.hashAllUnordered(
      days.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    nextPlan,
  );
}

@immutable
class HistoryCalendarDay {
  HistoryCalendarDay({
    required List<HistoryCalendarEntryRow> entries,
    required List<HistoryCalendarPlanRow> plans,
  }) : entries = List.unmodifiable(entries),
       plans = List.unmodifiable(plans);

  final List<HistoryCalendarEntryRow> entries;
  final List<HistoryCalendarPlanRow> plans;

  @override
  bool operator ==(Object other) =>
      other is HistoryCalendarDay &&
      listEquals(other.entries, entries) &&
      listEquals(other.plans, plans);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(entries), Object.hashAll(plans));
}

@immutable
class HistoryCalendarEntryRow {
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
  bool operator ==(Object other) =>
      other is HistoryCalendarEntryRow &&
      other.entryId == entryId &&
      other.title == title &&
      other.caption == caption &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(entryId, title, caption, amount);
}

@immutable
class HistoryCalendarPlanRow {
  const HistoryCalendarPlanRow({
    required this.date,
    required this.name,
    required this.amount,
  });

  final DateTime date;
  final String name;
  final Decimal amount;

  @override
  bool operator ==(Object other) =>
      other is HistoryCalendarPlanRow &&
      other.date == date &&
      other.name == name &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(date, name, amount);
}
