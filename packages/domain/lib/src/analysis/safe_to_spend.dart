import 'package:decimal/decimal.dart';
import 'package:domain/src/time/calendar_day.dart';
import 'package:domain/src/time/date_range.dart';
import 'package:meta/meta.dart';

// MARK: - Model

@immutable
class SafeToSpend {
  SafeToSpend({
    required this.spendableBalance,
    required this.cardsOwed,
    required this.plannedOutflows,
    required DateRange window,
    required DateTime? incomeAnchor,
    required this.amount,
  }) : window = DateRange(
         startOfDayUtc(window.start),
         startOfDayUtc(window.end),
       ),
       incomeAnchor = incomeAnchor == null ? null : startOfDayUtc(incomeAnchor);

  final Decimal spendableBalance;
  final Decimal cardsOwed;
  final Decimal plannedOutflows;
  final DateRange window;
  final DateTime? incomeAnchor;
  final Decimal amount;

  @override
  bool operator ==(Object other) {
    return other is SafeToSpend &&
        other.spendableBalance == spendableBalance &&
        other.cardsOwed == cardsOwed &&
        other.plannedOutflows == plannedOutflows &&
        other.window == window &&
        other.incomeAnchor == incomeAnchor &&
        other.amount == amount;
  }

  @override
  int get hashCode => Object.hash(
    spendableBalance,
    cardsOwed,
    plannedOutflows,
    window,
    incomeAnchor,
    amount,
  );

  @override
  String toString() =>
      'SafeToSpend(spendableBalance: $spendableBalance, cardsOwed: $cardsOwed, '
      'plannedOutflows: $plannedOutflows, window: $window, '
      'incomeAnchor: $incomeAnchor, amount: $amount)';
}
