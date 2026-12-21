import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class SafeToSpend extends Equatable {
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
  List<Object?> get props => [
    spendableBalance,
    cardsOwed,
    plannedOutflows,
    window,
    incomeAnchor,
    amount,
  ];

  @override
  String toString() =>
      'SafeToSpend(spendableBalance: ${decimalText(spendableBalance)}, cardsOwed: ${decimalText(cardsOwed)}, '
      'plannedOutflows: ${decimalText(plannedOutflows)}, window: $window, '
      'incomeAnchor: ${nullableText(incomeAnchor)}, amount: ${decimalText(amount)})';
}
