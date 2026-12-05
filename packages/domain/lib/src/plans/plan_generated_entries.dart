import 'package:domain/src/entries/entry.dart';
import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/plans/occurrence_id.dart';
import 'package:domain/src/plans/recurring_plan.dart';
import 'package:domain/src/time/calendar_day.dart';
import 'package:domain/src/time/date_range.dart';

const _includeAnchorOffset = Duration(days: 1);
const _occurrenceIDVersionIndex = 14;
const _occurrenceIDVersionDigit = '5';

Set<String> planGeneratedEntryIDs({
  required LedgerState ledger,
  required DateRange window,
  required DateTime today,
}) {
  final candidates = ledger.entries.values
      .where((entry) => entry.lifecycle.isActive && window.contains(entry.date))
      .toList();
  if (candidates.isEmpty) return {};

  final plans = ledger.plans.values.toList();
  final scheduled = _scheduledIDs(plans, startOfDayUtc(today));
  final recognised = <String>{};
  for (final entry in candidates) {
    if (scheduled.contains(entry.id) || _matchesPlanDate(entry, plans)) {
      recognised.add(entry.id);
    }
  }
  return recognised;
}

Set<String> _scheduledIDs(List<RecurringPlan> plans, DateTime today) {
  final ids = <String>{};
  for (final plan in plans) {
    final dates = plan.occurrences(
      after: plan.anchor.subtract(_includeAnchorOffset),
      upTo: today,
    );
    ids.addAll(dates.map((date) => OccurrenceID.make(plan.id, date)));
  }
  return ids;
}

bool _matchesPlanDate(Entry entry, List<RecurringPlan> plans) {
  if (entry.id[_occurrenceIDVersionIndex] != _occurrenceIDVersionDigit) {
    return false;
  }
  return plans.any(
    (plan) => OccurrenceID.make(plan.id, entry.date) == entry.id,
  );
}
