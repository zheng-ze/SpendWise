import 'package:decimal/decimal.dart';
import 'package:domain/src/accounting.dart';
import 'package:domain/src/accounts/account.dart';
import 'package:domain/src/accounts/account_type.dart';
import 'package:domain/src/analysis/plan_outlook.dart';
import 'package:domain/src/analysis/safe_to_spend.dart';
import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/plans/recurring_plan.dart';
import 'package:domain/src/time/calendar_day.dart';
import 'package:domain/src/time/date_range.dart';

const int _fallbackWindowDays = 31;
const Duration _oneDay = Duration(days: 1);

SafeToSpend safeToSpend({
  required LedgerState ledger,
  required Set<String> spendableAccountIDs,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final spendable = spendableAccountIDsIn(ledger, spendableAccountIDs);
  final cards = _activeCards(ledger);
  final anchor = _incomeAnchor(ledger, spendable, day);
  final window = DateRange(
    day,
    anchor ?? day.add(const Duration(days: _fallbackWindowDays)),
  );

  final balance = bookedSpendableBalance(ledger, spendable, day);
  final owed = _cardsOwed(ledger, cards);
  final cardIDs = {for (final card in cards) card.id};
  final outflows = _plannedOutflows(ledger, spendable, cardIDs, window);
  return SafeToSpend(
    spendableBalance: balance,
    cardsOwed: owed,
    plannedOutflows: outflows,
    window: window,
    incomeAnchor: anchor,
    amount: balance - owed - outflows,
  );
}

List<Account> _activeCards(LedgerState ledger) {
  final cards = <Account>[];
  for (final source in ledger.moneySources.values) {
    final account = source.asAccount;
    if (account == null) continue;
    if (!account.lifecycle.isActive || account.type != AccountType.card) {
      continue;
    }
    cards.add(account);
  }
  return cards;
}

Decimal _cardsOwed(LedgerState ledger, List<Account> cards) {
  final entries = ledger.entries.values.toList();
  final sourceIDs = ledger.moneySources.keys.toSet();
  var owed = Decimal.zero;
  for (final card in cards) {
    final total = Accounting.accountTotal(
      card,
      entries: entries,
      sourceIDs: sourceIDs,
      activePockets: ledger.activeSources,
    );
    if (total < Decimal.zero) owed -= total;
  }
  return owed;
}

DateTime? _incomeAnchor(
  LedgerState ledger,
  Set<String> spendable,
  DateTime today,
) {
  DateTime? earliest;
  for (final plan in ledger.plans.values) {
    if (!_isSpendableIncome(plan, spendable)) continue;
    final next = nextProjectedOccurrences(ledger, plan, today: today, count: 1);
    if (next.isEmpty) continue;
    final date = next.first.date;
    if (earliest == null || date.isBefore(earliest)) earliest = date;
  }
  return earliest;
}

bool _isSpendableIncome(RecurringPlan plan, Set<String> spendable) {
  final template = plan.template;
  return template.destinationID == null &&
      template.amount > Decimal.zero &&
      spendable.contains(template.sourceID);
}

Decimal _plannedOutflows(
  LedgerState ledger,
  Set<String> spendable,
  Set<String> cardIDs,
  DateRange window,
) {
  if (window.end == window.start) return Decimal.zero;

  final occurrences = projectedOccurrences(
    ledger,
    today: window.start,
    upTo: window.end.subtract(_oneDay),
  );
  var total = Decimal.zero;
  for (final occurrence in occurrences) {
    total += plannedOutflow(occurrence.entry, spendable, cardIDs);
  }
  return total;
}
