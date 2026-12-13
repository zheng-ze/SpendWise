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

sealed class HistoryCalendarViewState {
  const HistoryCalendarViewState();
}

final class HistoryCalendarPending extends HistoryCalendarViewState
    with Equatable {
  const HistoryCalendarPending();

  @override
  List<Object?> get props => [];
}

final class HistoryCalendarFailed extends HistoryCalendarViewState
    with Equatable {
  const HistoryCalendarFailed();

  @override
  List<Object?> get props => [];
}

final class HistoryCalendarReady extends HistoryCalendarViewState
    with Equatable {
  const HistoryCalendarReady(this.month);

  final HistoryCalendarMonth month;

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
