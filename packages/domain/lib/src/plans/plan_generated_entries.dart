import 'package:domain/src/entries/entry.dart';
import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/plans/occurrence_id.dart';
import 'package:domain/src/plans/recurring_plan.dart';
import 'package:domain/src/time/calendar_day.dart';
import 'package:domain/src/time/date_range.dart';

const _includeAnchorOffsetDays = 1;
const _occurrenceIDVersionIndex = 14;
const _occurrenceIDVersionDigit = '5';

Set<String> planGeneratedEntryIDs({
  required LedgerView ledger,
  required DateRange window,
  required DateTime today,
}) {
  final candidates = ledger.entries.values
      .where((entry) => entry.lifecycle.isActive && window.contains(entry.date))
      .toList();
  if (candidates.isEmpty) return {};

  final plans = ledger.plans.values.toList();
  final recognised = <String>{};
  final unresolved = <String>{};
  for (final entry in candidates) {
    if (_matchesPlanDate(entry, plans)) {
      recognised.add(entry.id);
    } else if (_isOccurrenceID(entry.id)) {
      unresolved.add(entry.id);
    }
  }
  if (unresolved.isEmpty) return recognised;

  return recognised
    ..addAll(_resolveBySchedule(plans, unresolved, startOfDayUtc(today)));
}

Set<String> _resolveBySchedule(
  List<RecurringPlan> plans,
  Set<String> unresolved,
  DateTime today,
) {
  final resolved = <String>{};
  for (final plan in plans) {
    final dates = plan.occurrences(
      after: subtractDays(plan.anchor, _includeAnchorOffsetDays),
      upTo: today,
    );
    for (final date in dates) {
      final id = OccurrenceID.make(plan.id, date);
      if (!unresolved.remove(id)) continue;
      resolved.add(id);
      if (unresolved.isEmpty) return resolved;
    }
  }
  return resolved;
}

bool _isOccurrenceID(String id) =>
    id.startsWith(_occurrenceIDVersionDigit, _occurrenceIDVersionIndex);

bool _matchesPlanDate(Entry entry, List<RecurringPlan> plans) {
  if (!_isOccurrenceID(entry.id)) return false;
  return plans.any(
    (plan) => OccurrenceID.make(plan.id, entry.date) == entry.id,
  );
}
